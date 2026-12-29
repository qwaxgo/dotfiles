#!/usr/bin/env bash
# LazyVim のキーを書き出して、素の Neovim・VS Code 用の設定を作り直す（自宅の Linux で、LazyVim を入れた後に）。
# lazy-lock.json を新しくしたら実行して、差分を確かめてコミットする。
# 設定は一時フォルダに写して使う（手元の設定と lazy-lock.json は書き換えない）
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r "$root/.config/nvim" "$tmp/nvim"
# gitsigns のキーは git のリポジトリのファイルを開いたときだけ定義される
git init -q "$tmp/repo"
printf 'return {}\n' > "$tmp/repo/a.lua"
git -C "$tmp/repo" add a.lua
git -C "$tmp/repo" -c user.name=genkeys -c user.email=genkeys@localhost commit -qm a
(cd "$tmp/repo" && XDG_CONFIG_HOME=$tmp DOTFILES_KEYS_OUT=$root/keys/lazyvim.json \
  timeout 120 nvim --headless "+luafile $root/scripts/genkeys-dump.lua" a.lua >/dev/null 2>&1) ||
  { echo "キーを書き出せなかった（LazyVim が入っているか確かめる）" >&2; exit 1; }
nvim -l "$root/scripts/genkeys.lua"
