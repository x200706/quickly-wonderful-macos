#!/bin/bash
# 整理 Dock：清掉重排，只留你要的 App。App 只是從 Dock 拿掉，不會被刪除。
#
#   bash dock.sh                         照下面的清單排
#   bash dock.sh apply "Notes" "Safari"  照你給的 App 排
#   bash dock.sh size 40                 改圖示大小（16 到 128）
#   bash dock.sh restore                 還原成第一次執行之前的樣子
#   bash dock.sh reset                   回到 Mac 剛買來的 Dock

# ---- 改這裡：一行一個，由左到右 --------------------------------------
# 名稱用「應用程式」資料夾裡的檔名，系統內建的用英文名。
# 同一個 App 有好幾種檔名就用 | 隔開，* 代表任何字。沒裝的會自動跳過。
DOCK_APPS=(
  "Apps"
  "Microsoft Edge"
  "Claude"
  "Claude Duet|Claude*Duet*"
  "LINE"
  "Visual Studio Code"
  "千問|千问*|千問*|Qianwen*|Qwen*"
  "DeskIn*"
  "ONLYOFFICE*"
  "Terminal"
  "Calculator"
  "Clock"
  "System Settings"
)
# ----------------------------------------------------------------------

STATE="$HOME/.quickly-wonderful-macos"
BACKUP="$STATE/dock-before.plist"

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; }

backup() {
  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  if [ -f "$BACKUP" ]; then
    echo "• 已經有最初的備份，不覆蓋"
    return
  fi
  if ! defaults export com.apple.dock "$BACKUP" || [ ! -s "$BACKUP" ]; then
    rm -f "$BACKUP"
    die "備份失敗，沒有改任何東西"
  fi
  echo "✓ 已備份：${BACKUP}"
}

# 印出 App 的完整路徑；找不到就回傳 1
find_app() {
  local patterns pattern dir app
  local IFS='|'
  set -f
  # shellcheck disable=SC2206  # 就是要用 | 拆開
  patterns=($1)
  set +f
  IFS=
  for pattern in "${patterns[@]}"; do
    for dir in /System/Applications /Applications "$HOME/Applications" /System/Applications/Utilities; do
      # shellcheck disable=SC2231  # 這裡需要展開 *
      for app in "$dir"/$pattern.app; do
        if [ -d "$app" ]; then
          printf '%s\n' "$app"
          return 0
        fi
      done
    done
  done
  return 1
}

apply() {
  local wanted app path i
  local found=()
  [ $# -gt 0 ] || set -- "${DOCK_APPS[@]}"

  # 先全部找過一遍，確定找得到才動 Dock
  for wanted in "$@"; do
    if app=$(find_app "$wanted"); then
      found[${#found[@]}]="$app"
    else
      echo "• 沒裝，跳過：${wanted%%|*}"
    fi
  done
  [ ${#found[@]} -gt 0 ] || die "清單裡的 App 一個都找不到，Dock 沒有改"

  backup
  defaults write com.apple.dock persistent-apps -array || die "清 Dock 失敗，請跑 bash dock.sh restore"
  for ((i = 0; i < ${#found[@]}; i++)); do
    app="${found[i]}"
    path=$(printf '%s' "$app" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')
    defaults write com.apple.dock persistent-apps -array-add \
      "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>${path}</string><key>_CFURLStringType</key><integer>0</integer></dict></dict></dict>" \
      || die "加入 ${app} 失敗，請跑 bash dock.sh restore"
    echo "✓ 已加入：$(basename "$app" .app)"
  done
  defaults write com.apple.dock show-recents -bool false
  killall Dock
  echo "✓ Dock 排好了。還原：bash dock.sh restore"
}

size() {
  case "${1:-}" in
    '' | *[!0-9]* | ????*) die "請給 16 到 128 的數字，例如 bash dock.sh size 40" ;;
  esac
  if [ "$1" -lt 16 ] || [ "$1" -gt 128 ]; then
    die "請給 16 到 128 的數字，例如 bash dock.sh size 40"
  fi
  backup
  defaults write com.apple.dock tilesize -int "$1" || die "改大小失敗"
  killall Dock
  echo "✓ 圖示大小改成 $1"
}

restore() {
  [ -f "$BACKUP" ] || die "找不到備份，沒有東西可以還原：${BACKUP}"
  plutil -lint "$BACKUP" >/dev/null || die "備份檔壞了，Dock 沒有改：${BACKUP}"
  # 先清掉再匯入，備份裡沒有的設定（例如後來改的大小）才不會留下來
  defaults delete com.apple.dock 2>/dev/null
  defaults import com.apple.dock "$BACKUP" || die "還原失敗，備份還在：${BACKUP}"
  killall Dock
  mv "$BACKUP" "$STATE/dock-restored-$(date +%Y%m%d-%H%M%S).plist"
  echo "✓ Dock 已還原"
}

reset() {
  backup
  defaults delete com.apple.dock || die "重設失敗"
  killall Dock
  echo "✓ Dock 回到預設值。後悔的話：bash dock.sh restore"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
case "${1:-apply}" in
  apply) [ $# -gt 0 ] && shift; apply "$@" ;;
  size) size "${2:-}" ;;
  restore) restore ;;
  reset) reset ;;
  -h | --help | help) usage ;;
  *) usage; exit 1 ;;
esac
