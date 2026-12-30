#!/bin/bash
# 快速設定：一項一項問，直接按 Enter 就是跳過。
#
#   bash setup.sh            開始設定
#   bash setup.sh restore    做過的項目，一項一項問要不要還原

HERE=$(cd "$(dirname "$0")" && pwd) || exit 1
DONE=
FAILED=

ask() {
  local answer=
  printf '\n%s [y/N] ' "$1"
  read -r answer || echo
  case "$answer" in y | Y | yes | YES) return 0 ;; *) echo "  跳過"; return 1 ;; esac
}

run() { # 名稱 腳本 參數…
  local name="$1" script="$2"
  shift 2
  if /bin/bash "$HERE/$script" "$@"; then DONE="$DONE ${name}"; else FAILED="$FAILED ${name}"; fi
}

setup() {
  local answer=
  echo "Quickly Wonderful macOS：每一項都可以跳過，改之前會先備份。"

  echo
  echo "軟體清單："
  /bin/bash "$HERE/apps.sh" list
  ask "1/5 安裝這些軟體？" && run 軟體 apps.sh install --yes

  ask "2/5 清掉 Dock，只留 dock.sh 清單裡的 App？" && run Dock dock.sh

  printf '\n3/5 終端機換深色配色？ 1 Mocha（最深） 2 Macchiato 3 Frappé，Enter 跳過：'
  read -r answer || echo
  case "$answer" in
    1) run 終端機配色 colors.sh mocha ;;
    2) run 終端機配色 colors.sh macchiato ;;
    3) run 終端機配色 colors.sh frappe ;;
    *) echo "  跳過" ;;
  esac

  answer=
  printf '\n4/5 美化提示列？ 1 彩色色塊（會裝 Starship 和一個字型） 2 簡單版（不裝東西），Enter 跳過：'
  read -r answer || echo
  case "$answer" in
    1) run 提示列 prompt.sh starship --yes ;;
    2) run 提示列 prompt.sh simple ;;
    *) echo "  跳過" ;;
  esac

  ask "5/5 改系統設定（輕點就是點擊、顯示副檔名、深色模式）？" && run 系統設定 settings.sh
}

# 有做過的才問
restore() {
  local state="$HOME/.quickly-wonderful-macos"
  if [ -s "$state/settings-before.txt" ]; then
    ask "還原系統設定？" && run 系統設定 settings.sh restore
  fi
  if grep -qsxF '# >>> quickly-wonderful-macos >>>' "${ZDOTDIR:-$HOME}/.zshrc"; then
    ask "還原提示列？" && run 提示列 prompt.sh restore
  fi
  if [ -f "$state/terminal-before.txt" ]; then
    ask "還原終端機配色？" && run 終端機配色 colors.sh restore
  fi
  if [ -f "$state/dock-before.plist" ]; then
    ask "還原 Dock？" && run Dock dock.sh restore
  fi
  if [ -s "$state/installed.txt" ]; then
    ask "移除 apps.sh 裝過的軟體？" && run 軟體 apps.sh restore --yes
  fi
}

[ "$(uname)" = Darwin ] || { echo "✗ 這支只能在 Mac 上跑" >&2; exit 1; }
case "${1:-setup}" in
  setup) setup ;;
  restore) restore ;;
  *) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac

echo
[ -z "$DONE" ] || echo "✓ 完成：${DONE# }"
if [ -n "$FAILED" ]; then
  echo "✗ 沒成功：${FAILED# }，往上看原因"
  exit 1
fi
[ -n "$DONE" ] || echo "沒有改任何東西。"
