#!/usr/bin/env bash
# 互換のため: Fedora（自宅）のセットアップは linux/install-home.sh にまとめた（引数も同じ）
exec bash "$(dirname "${BASH_SOURCE[0]}")/../linux/install-home.sh" "$@"
