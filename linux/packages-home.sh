# shellcheck shell=bash disable=SC2034
# 自宅の Linux（Fedora の WSL / USB SSD の COSMIC、Arch）で入れるパッケージ。linux/install-home.sh だけが読む。
# 職場の一覧は packages-work.sh（別のファイル。自宅の入口はそれを読まない）。
# 名前: PKG_<用途>_<OS>（OS の付かないものはどの OS でも）。ネイティブだけのもの（マルチメディア・入力メソッド
# など）は install.sh の各ステップに書いてある

PKG_BASE_fedora=(dnf5-plugins git curl wget unzip tar xz gzip which findutils procps-ng fontconfig
  zsh openssh-clients gcc gcc-c++ make jq python3 nodejs npm
  ripgrep fd-find fzf bat eza zoxide vim-enhanced glibc-langpack-en)
PKG_BASE_ubuntu=(git curl wget unzip tar xz-utils gzip findutils procps fontconfig
  zsh openssh-client build-essential jq python3 python3-venv nodejs npm
  ripgrep fd-find fzf bat eza zoxide vim locales)
PKG_BASE_arch=(git curl wget unzip tar jq zsh ripgrep fd fzf bat eza zoxide)

PKG_LOCALE_fedora=(langpacks-ja glibc-langpack-ja man-pages-ja
  google-noto-sans-cjk-fonts google-noto-serif-cjk-fonts google-noto-sans-mono-cjk-vf-fonts)
PKG_LOCALE_ubuntu=(language-pack-ja fonts-noto-cjk manpages-ja)

# HackGen（許可 font）が通らなかったときの代わり（許可 nerdfont）: ディストロの Cascadia Mono の Nerd Font 版と、
# 日本語を補う Noto Sans Mono CJK（ネイティブだけ。WSL の端末は Windows 側: windows/setup-*.ps1）
PKG_NERDFONT_fedora=(cascadia-mono-nf-fonts google-noto-sans-mono-cjk-vf-fonts)
PKG_NERDFONT_arch=(ttf-cascadia-mono-nerd noto-fonts-cjk)
PKG_NERDFONT_ubuntu=(fonts-cascadia-code fonts-noto-cjk)
PKG_ZSH=(zsh zoxide eza jq)

PKG_LAZYVIM_fedora=(neovim git gcc make unzip curl ripgrep fd-find fzf tree-sitter-cli nodejs npm python3-neovim wl-clipboard)
PKG_LAZYVIM_ubuntu=(git gcc make unzip curl ripgrep fd-find fzf nodejs npm python3-pynvim)
