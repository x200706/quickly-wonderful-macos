#!/bin/bash
# 用 Homebrew 一次裝好常用軟體。已經裝的會跳過。
#
#   bash apps.sh                    裝下面清單裡的
#   bash apps.sh install git iina   只裝你指定的（要用 Homebrew 的名稱）
#   bash apps.sh list               看清單，不安裝
#   bash apps.sh restore            移除這支腳本裝過的
#
# 安裝和移除前都會先問。加上 --yes 就不問，例如 bash apps.sh install git --yes
# 沒有 Homebrew 的話，會另外問要不要用官方指令安裝，這一題 --yes 也不會跳過。

# ---- 改這裡：Homebrew 名稱|在「應用程式」裡的檔名|說明 ----------------
# 指令類的軟體，中間那格留空。前面加 # 就是不裝。
APPS=(
  "git||版本控制"
  "fastfetch||印出彩色蘋果和電腦規格"
  "visual-studio-code|Visual Studio Code|寫程式"
  "onlyoffice|ONLYOFFICE|開 Word、Excel、PPT"
  # "iina|IINA|看影片"
)
# ----------------------------------------------------------------------

STATE="$HOME/.quickly-wonderful-macos"
LOG="$STATE/installed.txt"
export HOMEBREW_NO_ASK=1 # 這支腳本自己會先問，不用 Homebrew 再問一次
YES=

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

ask() {
  local answer=
  printf '%s [y/N] ' "$1"
  read -r answer || echo
  case "$answer" in y | Y | yes | YES) return 0 ;; *) return 1 ;; esac
}

find_brew() {
  local b
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$b" ]; then BREW="$b"; return 0; fi
  done
  BREW=$(command -v brew)
}

ensure_brew() {
  local line
  if ! find_brew; then
    echo "這台還沒有 Homebrew（Mac 的套件管理工具）。官方的安裝指令是："
    # shellcheck disable=SC2016  # 只是印出來給人看
    echo '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    echo "它會從 Homebrew 的 GitHub 下載安裝程式來執行，過程要輸入 Mac 密碼。"
    [ -t 0 ] || die "這裡沒辦法輸入密碼。請自己在終端機貼上那行，裝好再跑一次"
    ask "現在安裝 Homebrew？" || die "沒有安裝 Homebrew，先停在這裡"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
      || die "Homebrew 沒有裝成功"
    find_brew || die "找不到 Homebrew，開一個新的終端機視窗再試一次"
  fi
  # 讓新開的終端機找得到 brew
  line="eval \"\$(${BREW} shellenv)\""
  if ! command -v brew >/dev/null && ! grep -qsF "${BREW} shellenv" "$HOME/.zprofile"; then
    printf '\n%s\n' "$line" >> "$HOME/.zprofile"
    echo "✓ 已在 ~/.zprofile 加一行，讓終端機找得到 brew：${line}"
  fi
}

show_list() {
  local entry rest
  for entry in "${APPS[@]}"; do
    rest="${entry#*|}"
    echo "  • ${entry%%|*}：${rest#*|}"
  done
}

app_file_of() { # 清單裡有寫檔名就印出來
  local entry rest
  for entry in "${APPS[@]}"; do
    if [ "${entry%%|*}" = "$1" ]; then
      rest="${entry#*|}"
      printf '%s' "${rest%%|*}"
      return
    fi
  done
}

install_all() {
  local entry name file kind failed=
  if [ $# -eq 0 ]; then
    for entry in "${APPS[@]}"; do set -- "$@" "${entry%%|*}"; done
  fi
  for name in "$@"; do
    case "$name" in -* | *[!a-zA-Z0-9@._+/-]*) die "名稱不對：${name}" ;; esac
  done

  echo "準備安裝：$*"
  [ -n "$YES" ] || ask "開始安裝？" || die "沒有安裝任何東西"
  ensure_brew
  mkdir -p "$STATE" || die "建不了紀錄資料夾：${STATE}"

  for name in "$@"; do
    file=$(app_file_of "$name")
    if [ -n "$file" ] && { [ -d "/Applications/$file.app" ] || [ -d "$HOME/Applications/$file.app" ]; }; then
      echo "• 已經有了，跳過：${name}"
      continue
    fi
    if "$BREW" list "$name" >/dev/null 2>&1; then
      echo "• 已經有了，跳過：${name}"
      continue
    fi
    if "$BREW" info --formula "$name" >/dev/null 2>&1; then kind=--formula; else kind=--cask; fi
    if "$BREW" install "$kind" "$name" </dev/null; then
      echo "$kind $name" >> "$LOG"
      echo "✓ 裝好了：${name}"
    else
      failed="$failed $name"
    fi
  done
  [ -z "$failed" ] || die "這些沒裝成功：${failed}"
  echo "✓ 完成。移除：bash apps.sh restore"
}

restore() {
  local kind name left
  [ -s "$LOG" ] || die "沒有紀錄，這支腳本沒有裝過東西"
  find_brew || die "找不到 Homebrew"
  echo "這支腳本裝過："
  sed 's/^--[a-z]* /  • /' "$LOG"
  [ -n "$YES" ] || ask "全部移除？" || die "沒有移除任何東西"
  left=$(mktemp) || die "建不了暫存檔"
  while read -r kind name; do
    if ! "$BREW" list "$kind" "$name" >/dev/null 2>&1; then
      echo "• 已經不在了：${name}"
    elif "$BREW" uninstall "$kind" "$name" </dev/null; then
      echo "✓ 移除了：${name}"
    else
      echo "$kind $name" >> "$left"
    fi
  done < "$LOG"
  cat "$left" > "$LOG"
  rm -f "$left"
  [ ! -s "$LOG" ] || die "還有沒移除的，紀錄留在 ${LOG}"
  rm -f "$LOG"
  echo "✓ 移除完成。Homebrew 本身還在"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
args=()
for a in "$@"; do
  if [ "$a" = --yes ]; then YES=1; else args[${#args[@]}]="$a"; fi
done
set -- ${args[@]+"${args[@]}"}
case "${1:-install}" in
  install) [ $# -gt 0 ] && shift; install_all "$@" ;;
  list) show_list ;;
  restore) restore ;;
  -h | --help | help) usage ;;
  *) usage; exit 1 ;;
esac
