#!/bin/bash
# 更新パッケージ数をカウントしてファイルに書き出す
checkupdates | wc -l > /tmp/arch_updates
