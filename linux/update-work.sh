#!/usr/bin/env bash
# 職場の Linux の更新（公開から 7 日経ったものだけ。ロックは自宅で新しくしたものを pull）。自宅は update-home.sh
# 本体は linux/core/update.sh（入口を職場と自宅で分けて、取り違えの事故を防ぐ）。引数はそのまま渡す（-h で使い方）
DOTFILES_ENTRY=work exec bash "$(dirname "${BASH_SOURCE[0]}")/core/update.sh" "$@"
