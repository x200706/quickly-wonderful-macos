#!/bin/bash
# 幫內建的「終端機」換深色配色 Catppuccin。
#
#   bash colors.sh              Mocha，最深
#   bash colors.sh macchiato    比 Mocha 淺一階
#   bash colors.sh frappe       深色裡最淺，灰藍底
#   bash colors.sh restore      換回原本的配色
#
# 配色檔是 Catppuccin 官方做的（MIT 授權）：https://github.com/catppuccin/Terminal.app
# 這裡固定下載同一個版本，並核對檔案沒有被改過才匯入。

COMMIT=671f4e176c6223e66995a1d30d7ddd4e736721af
STATE="$HOME/.quickly-wonderful-macos"
BEFORE="$STATE/terminal-before.txt"
HERE=$(cd "$(dirname "$0")" && pwd) || exit 1

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

profile_exists() {
  [ "$(osascript - "$1" <<'APPLESCRIPT'
on run argv
  set profileName to (item 1 of argv) as text
  tell application "Terminal" to return (exists settings set profileName)
end run
APPLESCRIPT
)" = true ]
}

# use_profile 新視窗的預設 開機第一個視窗
use_profile() {
  osascript - "$1" "$2" <<'APPLESCRIPT'
on run argv
  set defaultName to (item 1 of argv) as text
  set startupName to (item 2 of argv) as text
  tell application "Terminal"
    set default settings to settings set defaultName
    set startup settings to settings set startupName
    repeat with w in windows
      try
        set current settings of tabs of w to settings set defaultName
      end try
    end repeat
  end tell
end run
APPLESCRIPT
}

# 用了彩色色塊提示列的話，字型和色塊顏色要跟著換
sync_prompt() {
  [ ! -f "$HERE/prompt.sh" ] || /bin/bash "$HERE/prompt.sh" sync
}

apply() {
  local flavor="$1" sum name tmp current i
  case "$flavor" in
    mocha) sum=6741e7fb8877c8640b4371ef53a7d2f80e8d882a66705425c23a7e2aa033cef0 ;;
    macchiato) sum=bbf58e668514940f241f1db79727c591b7dbe73201408fc93a681780b14f5664 ;;
    frappe) sum=ed107b03c8a66128661e6a58f04796e6b84ab0307c1c10c96c3dc7063992e7dc ;;
  esac
  name="catppuccin-${flavor}"

  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  if [ ! -f "$BEFORE" ]; then
    current=$(osascript -e 'tell application "Terminal" to return (name of default settings) & linefeed & (name of startup settings)') \
      && [ -n "$current" ] \
      || die "讀不到現在的配色，沒有改任何東西。跳出「想要控制終端機」時要按允許"
    printf '%s\n' "$current" > "$BEFORE" || die "備份失敗，沒有改任何東西"
    echo "✓ 已記住原本的配色：$(head -n 1 "$BEFORE")"
  fi

  if ! profile_exists "$name"; then
    tmp=$(mktemp -d) || die "建不了暫存資料夾"
    curl -fsSL -o "$tmp/$name.terminal" \
      "https://raw.githubusercontent.com/catppuccin/Terminal.app/${COMMIT}/themes/${name}.terminal" \
      || { rm -rf "$tmp"; die "下載失敗，檢查一下網路"; }
    if [ "$(shasum -a 256 "$tmp/$name.terminal" | cut -d ' ' -f 1)" != "$sum" ]; then
      rm -rf "$tmp"
      die "下載的檔案跟預期的不一樣，已停止，沒有匯入"
    fi
    open -a Terminal "$tmp/$name.terminal"
    for ((i = 0; i < 20; i++)); do
      profile_exists "$name" && break
      sleep 0.5
    done
    rm -rf "$tmp"
    profile_exists "$name" || die "終端機沒有匯入成功，再跑一次試試"
  fi

  use_profile "$name" "$name" || die "換配色失敗"
  sync_prompt
  echo "✓ 換成 ${name} 了。還原：bash colors.sh restore"
}

restore() {
  local default startup
  [ -f "$BEFORE" ] || die "沒有紀錄，沒有東西可以還原"
  default=$(sed -n 1p "$BEFORE")
  startup=$(sed -n 2p "$BEFORE")
  use_profile "$default" "${startup:-$default}" || die "還原失敗。可以手動選：終端機 > 設定 > 描述檔 > ${default}"
  rm -f "$BEFORE"
  sync_prompt
  echo "✓ 換回 ${default} 了。Catppuccin 還留在描述檔清單，不要的話可以自己刪"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
case "${1:-mocha}" in
  mocha | macchiato | frappe) apply "${1:-mocha}" ;;
  restore) restore ;;
  -h | --help | help) usage ;;
  *) usage; exit 1 ;;
esac
