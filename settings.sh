#!/bin/bash
# 幾個改一次就好的系統設定，從 Windows 換過來會比較順。
#
#   bash settings.sh                 三個都改
#   bash settings.sh dark tap        只改指定的
#   bash settings.sh restore         還原成改之前的樣子
#
# 可以選的：
#   tap    輕碰觸控板就算點擊
#   ext    Finder 顯示所有副檔名
#   dark   深色模式

STATE="$HOME/.quickly-wonderful-macos"
SAVED="$STATE/settings-before.txt"

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; }

# d any|host 其他參數：host 是「只屬於這台電腦」的設定
d() {
  local scope="$1"
  shift
  if [ "$scope" = host ]; then defaults -currentHost "$@"; else defaults "$@"; fi
}

# 第一次改某個設定之前，先記下原本的值；本來沒設定就記 missing
remember() { # scope domain key
  local value
  grep -qsF "$1 $2 $3 " "$SAVED" && return
  value=$(d "$1" read "$2" "$3" 2>/dev/null) || value=missing
  echo "$1 $2 $3 $value" >> "$SAVED" || die "備份失敗，已停止"
}

set_bool() { # scope domain key
  remember "$1" "$2" "$3"
  d "$1" write "$2" "$3" -bool true || die "寫入失敗：$2 $3"
}

set_dark() { # true|false
  osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $1" >/dev/null
}

apply() {
  local item
  [ $# -gt 0 ] || set -- tap ext dark
  for item in "$@"; do
    case "$item" in tap | ext | dark) ;; *) usage; exit 1 ;; esac
  done
  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  for item in "$@"; do
    case "$item" in
      tap)
        set_bool any com.apple.AppleMultitouchTrackpad Clicking
        set_bool any com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking
        remember host NSGlobalDomain com.apple.mouse.tapBehavior
        d host write NSGlobalDomain com.apple.mouse.tapBehavior -int 1 || die "寫入失敗：輕點"
        echo "✓ 輕點就是點擊（要登出再登入才會生效）"
        ;;
      ext)
        set_bool any NSGlobalDomain AppleShowAllExtensions
        killall Finder
        echo "✓ Finder 會顯示副檔名"
        ;;
      dark)
        remember any NSGlobalDomain AppleInterfaceStyle
        set_dark true || die "沒有切成深色。跳出「想要控制 System Events」時要按允許"
        echo "✓ 切成深色模式"
        ;;
    esac
  done
  echo "還原：bash settings.sh restore"
}

restore() {
  local scope domain key value failed=
  [ -s "$SAVED" ] || die "沒有紀錄，沒有東西可以還原"
  while read -r scope domain key value; do
    case "$key" in
      AppleInterfaceStyle)
        if [ "$value" = Dark ]; then set_dark true; else set_dark false; fi </dev/null || failed=1
        ;;
      *)
        if [ "$value" = missing ]; then
          d "$scope" delete "$domain" "$key" 2>/dev/null
        elif [ "$key" = com.apple.mouse.tapBehavior ]; then
          d "$scope" write "$domain" "$key" -int "$value" || failed=1
        elif [ "$value" = 1 ]; then
          d "$scope" write "$domain" "$key" -bool true || failed=1
        else
          d "$scope" write "$domain" "$key" -bool false || failed=1
        fi
        ;;
    esac
  done < "$SAVED"
  killall Finder
  [ -z "$failed" ] || die "有些沒還原成功，紀錄還在：${SAVED}"
  rm -f "$SAVED"
  echo "✓ 已還原。觸控板的設定要登出再登入才會生效"
  echo "  外觀原本是「自動」的話，請到 系統設定 > 外觀 再選一次自動"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
case "${1:-}" in
  restore) restore ;;
  -h | --help | help) usage ;;
  *) apply "$@" ;;
esac
