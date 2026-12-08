#!/usr/bin/env bash
# 端末エミュレーターの設定だけを入れる（自宅用の扱い）: HackGen Console NF と WezTerm（本体 + ~/.config/wezterm のリンク
# + プラグイン）。シェルや Neovim などほかのステップは入れない。ネイティブの Fedora / Ubuntu だけ（WSL は Windows 側の端末）。
# 使い道: ほかのリポジトリ（AI ラボの dotfiles-ailab など）から、端末だけこの設定にそろえたいとき。
#   git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles && ~/.dotfiles/linux/install-terminal.sh
# GPU の無いリモートデスクトップ（xrdp など）では、セッションに WEZTERM_REMOTE_DESKTOP=1 を入れると CPU で描く。
# 職場のマシンでは使わない（職場は linux/install-work.sh fonts wezterm。許可の表に従う）。
DOTFILES_ENTRY=home exec bash "$(dirname "${BASH_SOURCE[0]}")/core/install.sh" fonts wezterm
