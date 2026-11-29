#!/usr/bin/env bash
# USB SSD（起動用 500GB）に入れた Fedora を、ほかの PC でも起動できるようにする。
# その Fedora の上で、自分のユーザーで実行（必要な所だけ sudo）:
#   ~/.dotfiles/fedora/portable-usb.sh            # 全部
#   ~/.dotfiles/fedora/portable-usb.sh check data # 指定したステップだけ
# ステップ: check initramfs efi grub drivers system data
#
# ディスクには触らない。分割（Anaconda の「手動パーティション設定」）とデータ用 1TB のマウント設定
# （GNOME ディスク / KDE パーティションマネージャ）はウィザードで手で行い、ここでは結果を確かめる。
# 先に fedora/install.sh（RPM Fusion は step native）を済ませておく。手順: docs/fedora-plan.md
set -euo pipefail

ALL_STEPS=(check initramfs efi grub drivers system data)

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
note() { printf '\033[1;32m  ->\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
pkg()  { sudo dnf install -y --skip-unavailable "$@"; }

# マウント先 $1 が載っている物理ディスク名（sda など）。LUKS や btrfs のサブボリュームも辿る
disk_of() {
  local src
  src=$(findmnt -no SOURCE "$1" 2>/dev/null | sed 's/\[.*\]//') || return 1
  [[ -n $src ]] || return 1
  lsblk -snro NAME,TYPE "$src" | awk '$2 == "disk" { print $1; exit }'
}

# ---------------------------------------------------------------------------
step_check() {
  log "check: 起動ディスクの確認"
  local root boot esp tran
  root=$(disk_of /) || die "/ のディスクが分からない"
  tran=$(lsblk -dno TRAN "/dev/$root")
  lsblk -dno NAME,TRAN,SIZE,MODEL "/dev/$root" | sed 's/^/     /'
  if [[ $tran != usb ]]; then
    warn "/ は USB 接続のディスクではない（$tran）"
    read -rp "  このまま続ける? [y/N] " a
    [[ $a == [yY] ]] || exit 1
  fi
  # よくある失敗: Anaconda が内蔵ディスクの EFI システムパーティションを使ってしまう。
  # そうなると USB SSD だけ持ち出しても起動しない
  for mp in /boot/efi /boot; do
    findmnt -n "$mp" >/dev/null || continue
    boot=$(disk_of "$mp")
    if [[ $boot != "$root" ]]; then
      die "$mp が別のディスク（$boot）にある: 内蔵ディスクを外す（BIOS で無効にする）か、Anaconda で USB SSD だけを選んで入れ直す"
    fi
  done
  esp=$(disk_of /boot/efi || true)
  note "/, /boot, /boot/efi はすべて $root（${esp:+ESP も同じ}）"
}

# ---------------------------------------------------------------------------
step_initramfs() {
  log "initramfs: この PC 用だけでなく、全ドライバ入りにする（ほかの PC のストレージ・USB でも起動）"
  sudo tee /etc/dracut.conf.d/90-portable.conf >/dev/null <<'EOF'
# fedora/portable-usb.sh: initramfs with every driver, not only this PC's
hostonly="no"
hostonly_cmdline="no"
EOF
  sudo dracut --regenerate-all --force
  note "作り直した（初回は数分かかる。サイズは大きくなる）"
}

# ---------------------------------------------------------------------------
step_efi() {
  log "efi: NVRAM に登録の無い PC でも起動する（\\EFI\\BOOT\\BOOTX64.EFI のフォールバック）"
  local fb=/boot/efi/EFI/BOOT/BOOTX64.EFI
  if ! sudo test -f "$fb"; then
    warn "$fb が無いので shim と grub を入れ直す"
    sudo dnf reinstall -y shim-x64 grub2-efi-x64
  fi
  sudo test -f "$fb" || die "$fb ができない"
  # fbx64.efi: 初めての PC で起動したとき、その PC の NVRAM に Fedora の項目を作る
  sudo test -f /boot/efi/EFI/BOOT/fbx64.efi || warn "fbx64.efi が無い（起動はできるが、毎回フォールバックで起動する）"
  note "フォールバックあり。署名済み shim なので Secure Boot が有効な PC でも起動する"
}

# ---------------------------------------------------------------------------
step_grub() {
  log "grub: メニューを毎回出す・USB の省電力を切る"
  # Fedora は既定でメニューを隠す。ほかの PC で起動したとき選べるように出す
  sudo grub2-editenv - unset menu_auto_hide
  if grep -q '^GRUB_TIMEOUT=' /etc/default/grub; then
    sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub
  else
    echo 'GRUB_TIMEOUT=5' | sudo tee -a /etc/default/grub >/dev/null
  fi
  # USB SSD が省電力で切れて固まる・読み取り専用になるのを防ぐ
  sudo grubby --update-kernel=ALL --args="usbcore.autosuspend=-1"
  sudo grub2-mkconfig -o /boot/grub2/grub.cfg
}

# ---------------------------------------------------------------------------
step_drivers() {
  log "drivers: どの PC の GPU でも動くもの（ファームウェア・Mesa・動画支援）"
  pkg linux-firmware mesa-dri-drivers mesa-vulkan-drivers mesa-va-drivers libva-utils \
      intel-media-driver libva-intel-driver
  note "NVIDIA のプロプライエタリドライバ（akmod-nvidia）は入れない: PC ごとに要否が違い、Secure Boot では署名も要る。nouveau で動く"
}

# ---------------------------------------------------------------------------
step_system() {
  log "system: SSD への書き込みを抑え、休止状態を切る"
  sudo mkdir -p /etc/systemd/journald.conf.d
  sudo tee /etc/systemd/journald.conf.d/90-portable.conf >/dev/null <<'EOF'
# fedora/portable-usb.sh: keep the journal small on the USB SSD
[Journal]
SystemMaxUse=200M
EOF
  sudo systemctl restart systemd-journald
  sudo systemctl enable --now fstrim.timer
  # 休止状態はほかの PC で起動すると壊れるので使わない（スリープは使える）
  sudo systemctl mask hibernate.target hybrid-sleep.target suspend-then-hibernate.target
}

# ---------------------------------------------------------------------------
# データ用 SSD: マウントの設定はウィザードで手で行い、ここでは nofail を確かめる
check_data_mounts() {
  local root found=0 dev mp opts disk
  root=$(disk_of /)
  while read -r dev mp _ opts _; do
    [[ $dev == \#* || -z $dev ]] && continue
    case $mp in /|/boot|/boot/efi|/home|none|swap) continue ;; esac
    disk=$(lsblk -snro NAME,TYPE "$(findfs "$dev" 2>/dev/null || echo "$dev")" 2>/dev/null \
      | awk '$2 == "disk" { print $1; exit }')
    [[ -n $disk && $disk != "$root" ]] || continue
    found=1
    if [[ ,$opts, == *,nofail,* ]]; then
      note "$mp（$disk）: nofail あり。データ用 SSD を挿していなくても起動する"
    else
      warn "$mp（$disk）に nofail が無い: データ用 SSD を挿さずに起動すると止まる。ウィザードのマウントオプションに nofail,x-systemd.device-timeout=10s を足す"
    fi
  done < /etc/fstab
  ((found)) || note "起動用ディスク以外のマウントは /etc/fstab に無い（データ用 SSD はまだ設定していない）"
}

step_data() {
  log "data: データ用 SSD（1TB）のマウント（ウィザードで手動）"
  cat <<'EOF'
     ウィザード（GNOME ディスク、KDE はパーティションマネージャ）で:
       1. データ用 SSD（1TB）を選ぶ。必要なら初期化（ext4 か btrfs、ラベル DATA）
       2. 歯車 > マウントオプションを編集: 「システム起動時にマウント」を ON、マウントポイント /data
       3. マウントオプションに nofail,x-systemd.device-timeout=10s を足す
          （データ用 SSD を挿していない PC・挿し忘れでも起動が止まらない）
EOF
  if have gnome-disks; then
    read -rp "  GNOME ディスクを開く? [y/N] " a
    [[ $a == [yY] ]] && (gnome-disks >/dev/null 2>&1 &)
  elif have partitionmanager; then
    read -rp "  KDE パーティションマネージャを開く? [y/N] " a
    [[ $a == [yY] ]] && (partitionmanager >/dev/null 2>&1 &)
  fi
  read -rp "  設定が終わったら Enter（まだなら Enter で確認だけ）... " _
  check_data_mounts
}

# ---------------------------------------------------------------------------
main() {
  [[ $EUID -ne 0 ]] || die "root ではなく自分のユーザーで実行する"
  [[ -r /etc/fedora-release ]] || die "Fedora ではない"
  if [[ -n ${WSL_DISTRO_NAME:-} ]] || grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
    die "WSL では使わない（USB SSD に入れたネイティブの Fedora 用）"
  fi
  [[ -d /sys/firmware/efi ]] || die "UEFI で起動していない（レガシー BIOS 起動は対象外）"
  local steps=("$@") s
  ((${#steps[@]})) || steps=("${ALL_STEPS[@]}")
  for s in "${steps[@]}"; do
    declare -F "step_$s" >/dev/null || die "知らないステップ: $s（ステップ: ${ALL_STEPS[*]}）"
  done
  sudo -v
  for s in "${steps[@]}"; do "step_$s"; done
  log "完了。再起動して確かめ、できればほかの PC でも USB SSD から起動してみる"
}

main "$@"
