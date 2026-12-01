#!/usr/bin/env bash
# 職場の Linux のセットアップ（Ubuntu LTS の WSL）。最低限のものと、許可（allow.json）が出たものだけ。自宅は install-home.sh
# 本体は linux/core/install.sh（入口を職場と自宅で分けて、取り違えの事故を防ぐ）。引数はそのまま渡す（-h で使い方）
DOTFILES_ENTRY=work exec bash "$(dirname "${BASH_SOURCE[0]}")/core/install.sh" "$@"
