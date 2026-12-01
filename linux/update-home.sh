#!/usr/bin/env bash
# 自宅の Linux の更新（公開から 7 日経ったものだけ。--bump も自宅で）。職場は update-work.sh
# 本体は linux/core/update.sh（入口を職場と自宅で分けて、取り違えの事故を防ぐ）。引数はそのまま渡す（-h で使い方）
DOTFILES_ENTRY=home exec bash "$(dirname "${BASH_SOURCE[0]}")/core/update.sh" "$@"
