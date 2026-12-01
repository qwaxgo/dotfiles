#!/usr/bin/env bash
# 互換のため: Fedora と Ubuntu のセットアップは linux/install.sh にまとめた（引数も同じ）
exec "$(dirname "${BASH_SOURCE[0]}")/../linux/install.sh" "$@"
