#!/usr/bin/env bash
# ホームディレクトリの日本語フォルダ (デスクトップ, ダウンロード, ...) を英語名に変更する。
# 中身は新しいフォルダへ移動し、user-dirs.dirs と Dolphin / GTK のブックマークも更新する。
# 何度実行しても安全 (既に英語名なら何もしない)。
set -euo pipefail

DIRS_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs"

declare -A ENGLISH=(
  [XDG_DESKTOP_DIR]=Desktop
  [XDG_DOWNLOAD_DIR]=Downloads
  [XDG_TEMPLATES_DIR]=Templates
  [XDG_PUBLICSHARE_DIR]=Public
  [XDG_DOCUMENTS_DIR]=Documents
  [XDG_MUSIC_DIR]=Music
  [XDG_PICTURES_DIR]=Pictures
  [XDG_VIDEOS_DIR]=Videos
)

declare -A OLD=()
if [[ -r "$DIRS_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$DIRS_FILE"
  for key in "${!ENGLISH[@]}"; do
    OLD[$key]="${!key:-}"
  done
fi

urlencode() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$1"
}

# ブックマーク内のパスを置換 (file:// URL はパーセントエンコードされている)
BOOKMARK_FILES=(
  "$HOME/.local/share/user-places.xbel"
  "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/bookmarks"
)
replace_in_bookmarks() {
  local old="$1" new="$2" f
  local old_enc new_enc
  old_enc="$(urlencode "$old")"
  new_enc="$(urlencode "$new")"
  for f in "${BOOKMARK_FILES[@]}"; do
    [[ -f "$f" ]] || continue
    python3 - "$f" "file://$old_enc" "file://$new_enc" <<'PY'
import re, sys
path, old, new = sys.argv[1:]
with open(path, encoding="utf-8") as fh:
    text = fh.read()
# 完全一致 or サブパス (old/...) のみ置換し、前方一致の別フォルダは触らない
updated = re.sub(re.escape(old) + r'(?=[/"\s]|$)', new, text, flags=re.M)
if updated != text:
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(updated)
PY
  done
}

for key in "${!ENGLISH[@]}"; do
  old="${OLD[$key]:-}"
  new="$HOME/${ENGLISH[$key]}"
  [[ -n "$old" && "$old" != "$new" && -d "$old" ]] || continue

  if [[ ! -e "$new" ]]; then
    mv -- "$old" "$new"
    echo "移動: $old -> $new"
  else
    # 既に英語フォルダがある場合は中身を統合 (同名ファイルは上書きしない)
    shopt -s dotglob nullglob
    for item in "$old"/*; do
      if [[ -e "$new/$(basename -- "$item")" ]]; then
        echo "スキップ (同名あり): $item" >&2
      else
        mv -- "$item" "$new/"
      fi
    done
    shopt -u dotglob nullglob
    if rmdir -- "$old" 2>/dev/null; then
      echo "統合: $old -> $new"
    else
      echo "警告: $old に残ったファイルがあるため削除しませんでした" >&2
    fi
  fi
  replace_in_bookmarks "$old" "$new"
done

# user-dirs.dirs を英語名で再生成し、ログイン時の名前変更ダイアログを抑止
LC_ALL=C xdg-user-dirs-update --force
echo "en_US" > "${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.locale"

echo "完了しました。反映のため再ログインしてください。"
