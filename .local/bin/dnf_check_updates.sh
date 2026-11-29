#!/bin/bash
# 更新パッケージ数をカウントしてファイルに書き出す（Fedora 版。Arch は pacman_check_updates.sh）
dnf check-update -q 2>/dev/null | grep -c '^[[:alnum:]]' > /tmp/fedora_updates || true
