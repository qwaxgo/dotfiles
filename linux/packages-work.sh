# shellcheck shell=bash disable=SC2034
# 職場の Linux（Ubuntu LTS の WSL）で入れるパッケージ（apt）。linux/install-work.sh だけが読む。
# 自宅の一覧（packages-home.sh）とは別のファイル: 職場の入口は自宅の一覧を読まない（取り違えの事故を防ぐ）。
#
# 方針: 開発に最低限要る端末とエディタのセットだけ。ほかは許可（allow.json）があるときだけ（install.sh の各ステップ）。
#       セキュリティと開発の業務に関係ないものは一切入れない。足すときは、迷えば本人に確かめる（docs/work-fallbacks.md）
# 名前: PKG_<用途>_<OS>。職場は Ubuntu だけ（WORK_OS）

WORK_OS=ubuntu

# スクリプトに要るもの・SSH・シェル・エディタ（vim）・検索（ripgrep。Windows の winget にも入れる）
PKG_BASE_ubuntu=(git curl unzip tar gzip jq openssh-client zsh bat zoxide ripgrep vim locales)
# 日本語の表示・メッセージ・マニュアル
PKG_LOCALE_ubuntu=(language-pack-ja fonts-noto-cjk manpages-ja)
# eza は許可 font か nerdfont があるときだけ（アイコンが Nerd Font 前提。install.sh の step_zsh）
# HackGen（許可 font）が通らなかったときの代わり（許可 nerdfont）: ディストロの Cascadia Mono の Nerd Font 版と、
# 日本語を補う Noto Sans Mono CJK（ネイティブだけ。WSL の端末は Windows 側: windows/setup-*.ps1）
# Ubuntu の fonts-cascadia-code は 2404.23 からの版にだけ NF が入る（無ければ install.sh が知らせ、アイコンなしにする）
PKG_NERDFONT_ubuntu=(fonts-cascadia-code fonts-noto-cjk)
PKG_ZSH=(zsh zoxide jq)
# allow に nvim があるときだけ（step_lazyvim）
PKG_LAZYVIM_ubuntu=(git gcc make unzip curl ripgrep fd-find fzf nodejs npm python3-pynvim)
