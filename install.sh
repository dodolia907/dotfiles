#!/usr/bin/env bash
# dotfiles をホームディレクトリへインストールする。
# 既存ファイルが異なる場合は <file>.bak.<日時> にバックアップしてからコピーする。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

FILES=(
  .vimrc
  .xinputrc
  .config/plasma-workspace/env/fcitx5-wayland.sh
)

for f in "${FILES[@]}"; do
  src="$REPO_DIR/$f"
  dst="$HOME/$f"
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" ]] && ! cmp -s "$src" "$dst"; then
    backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    mv -- "$dst" "$backup"
    echo "バックアップ: $dst -> $backup"
  fi
  if ! cmp -s "$src" "$dst" 2>/dev/null; then
    cp -- "$src" "$dst"
    echo "インストール: $dst"
  fi
done

# ホームディレクトリの日本語フォルダを英語名へ
"$REPO_DIR/scripts/xdg-dirs-english.sh"
