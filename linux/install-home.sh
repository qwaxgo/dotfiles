#!/usr/bin/env bash
# 自宅の Linux のセットアップ（Fedora の WSL / USB SSD の COSMIC、Arch）。職場は install-work.sh
# 本体は linux/core/install.sh（入口を職場と自宅で分けて、取り違えの事故を防ぐ）。引数はそのまま渡す（-h で使い方）
DOTFILES_ENTRY=home exec bash "$(dirname "${BASH_SOURCE[0]}")/core/install.sh" "$@"
