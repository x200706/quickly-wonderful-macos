#!/bin/bash
# 美化終端機的提示列（zsh）。
#
#   bash prompt.sh            彩色色塊版：資料夾、git、時間、跑了多久，用 Starship 畫的
#   bash prompt.sh simple     簡單版：資料夾名稱加一個箭頭，不用裝任何東西
#   bash prompt.sh sync       換過終端機配色以後，把字型和色塊顏色對上（colors.sh 會自己跑）
#   bash prompt.sh restore    回到原本的提示列和字型
#
# 彩色色塊版會用 Homebrew 裝 Starship 和 Meslo 字型，安裝前會先問，加 --yes 就不問。
# ~/.zshrc 只加一段有標記的設定，重複跑是更新那一段。不會動你自己的 ~/.config/starship.toml。

BEGIN='# >>> quickly-wonderful-macos >>>'
END='# <<< quickly-wonderful-macos <<<'
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
STATE="$HOME/.quickly-wonderful-macos"
CONFIG="$STATE/starship.toml"
FONTS="$STATE/fonts-before.txt"
FONT=MesloLGSNF-Regular # MesloLGS Nerd Font 在系統裡的名稱
HERE=$(cd "$(dirname "$0")" && pwd) || exit 1

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

starship_block() {
  cat <<'ZSH'
export CLICOLOR=1
setopt AUTO_CD
for _qwm_starship in /opt/homebrew/bin/starship /usr/local/bin/starship ${commands[starship]}; do
  [[ -x $_qwm_starship ]] && break
done
if [[ -x $_qwm_starship ]]; then
  export STARSHIP_CONFIG="$HOME/.quickly-wonderful-macos/starship.toml"
  eval "$($_qwm_starship init zsh)"
else
  PROMPT='%F{magenta}%1~%f %F{cyan}❯%f '
fi
unset _qwm_starship
ZSH
}

simple_block() {
  cat <<'ZSH'
export CLICOLOR=1
setopt AUTO_CD
PROMPT='%F{magenta}%1~%f %F{cyan}❯%f '
ZSH
}

# 印出拿掉標記區塊之後的 .zshrc；標記不成對就失敗，避免誤刪
without_block() {
  awk -v b="$BEGIN" -v e="$END" '
    $0 == b { if (inside) bad = 1; inside = 1; next }
    $0 == e { if (!inside) bad = 1; inside = 0; next }
    !inside { print }
    END { exit (inside || bad) }
  ' "$ZSHRC"
}

write_block() { # starship 或 simple
  local tmp
  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  tmp=$(mktemp) || die "建不了暫存檔"
  if [ -f "$ZSHRC" ]; then
    without_block > "$tmp" || { rm -f "$tmp"; die "${ZSHRC} 裡的標記不成對，請先手動整理，沒有改這個檔"; }
    if [ ! -f "$STATE/zshrc-before" ]; then
      cp "$ZSHRC" "$STATE/zshrc-before" || { rm -f "$tmp"; die "備份失敗，沒有改 ${ZSHRC}"; }
      echo "✓ 已備份：${STATE}/zshrc-before"
    fi
  fi
  { echo "$BEGIN"; "$1_block"; echo "$END"; } >> "$tmp"
  # 用 cat 寫回去，.zshrc 是捷徑（symlink）也不會被換掉
  cat "$tmp" > "$ZSHRC" || { rm -f "$tmp"; die "寫入 ${ZSHRC} 失敗"; }
  rm -f "$tmp"
}

find_starship() {
  for STARSHIP in /opt/homebrew/bin/starship /usr/local/bin/starship "$(command -v starship)"; do
    [ -n "$STARSHIP" ] && [ -x "$STARSHIP" ] && return 0
  done
  return 1
}

has_font() {
  [ -f "$HOME/Library/Fonts/MesloLGSNerdFont-Regular.ttf" ] || [ -f /Library/Fonts/MesloLGSNerdFont-Regular.ttf ]
}

# 終端機現在預設的描述檔名稱
current_profile() {
  osascript -e 'tell application "Terminal" to return name of default settings' 2>/dev/null
}

get_font() { # 描述檔
  osascript - "$1" 2>/dev/null <<'APPLESCRIPT'
on run argv
  set profileName to (item 1 of argv) as text
  tell application "Terminal" to return font name of settings set profileName
end run
APPLESCRIPT
}

set_font() { # 描述檔 字型
  osascript - "$1" "$2" >/dev/null 2>&1 <<'APPLESCRIPT'
on run argv
  set profileName to (item 1 of argv) as text
  set newFont to (item 2 of argv) as text
  tell application "Terminal" to set font name of settings set profileName to newFont
end run
APPLESCRIPT
}

# 剛裝好的字型，macOS 有時候認不到，終端機會不報錯直接忽略。認不到就登錄 MesloLGS 的四個字型檔
register_font() {
  local dir
  for dir in "$HOME/Library/Fonts" /Library/Fonts; do
    [ -f "$dir/MesloLGSNerdFont-Regular.ttf" ] && break
  done
  [ -f "$dir/MesloLGSNerdFont-Regular.ttf" ] || return 1
  osascript -l JavaScript - "$FONT" "$dir" >/dev/null 2>&1 <<'JXA'
ObjC.import('AppKit')
ObjC.import('CoreText')
function run(argv) {
  const known = () => !$.NSFont.fontWithNameSize(argv[0], 12).isNil()
  if (known()) return
  for (const style of ['Regular', 'Bold', 'Italic', 'BoldItalic']) {
    const url = $.NSURL.fileURLWithPath(argv[1] + '/MesloLGSNerdFont-' + style + '.ttf')
    $.CTFontManagerRegisterFontsForURL(url, 2, null) // 2 = 這個使用者，重開機後也有效
  }
  for (let i = 0; i < 10 && !known(); i++) delay(0.5)
  if (!known()) throw new Error('font not registered')
}
JXA
}

is_nerd() { case "$1" in MesloLGSNF* | 'MesloLGS N'*) return 0 ;; *) return 1 ;; esac; }

manual_font() {
  echo "• 字型沒有自動換成功，圖示會變成方塊。請手動換："
  echo "  終端機 > 設定 > 描述檔 > 文字 > 字體的「更改」> 選 MesloLGS Nerd Font"
}

# 把現在的描述檔換成 Nerd Font，色塊顏色對上 Catppuccin 的哪一款
sync() {
  local profile old palette tmp
  profile=$(current_profile)
  case "$profile" in
    catppuccin-macchiato) palette=catppuccin_macchiato ;;
    catppuccin-frappe) palette=catppuccin_frappe ;;
    *) palette=catppuccin_mocha ;;
  esac
  tmp=$(mktemp) || die "建不了暫存檔"
  sed "s/^palette = .*/palette = '${palette}'/" "$CONFIG" > "$tmp" && cat "$tmp" > "$CONFIG"
  rm -f "$tmp"

  if [ -z "$profile" ] || ! old=$(get_font "$profile") || [ -z "$old" ]; then
    manual_font
    return
  fi
  register_font # 認不到也繼續，後面會檢查字型有沒有換成功
  ! is_nerd "$old" || return 0
  # 每個描述檔只記第一次的字型，一行一個：字型<Tab>描述檔
  if ! cut -f 2 "$FONTS" 2>/dev/null | grep -qxF -- "$profile"; then
    printf '%s\t%s\n' "$old" "$profile" >> "$FONTS" || die "備份字型失敗"
  fi
  set_font "$profile" "$FONT"
  if is_nerd "$(get_font "$profile")"; then
    echo "✓ 終端機字型換成 MesloLGS Nerd Font（描述檔：${profile}）"
  else
    manual_font
  fi
}

restore_fonts() {
  local font profile
  [ -f "$FONTS" ] || return 0
  while IFS=$'\t' read -r font profile; do
    if set_font "$profile" "$font" </dev/null; then
      echo "✓ 字型換回 ${font}（描述檔：${profile}）"
    else
      echo "• 字型沒換回去，描述檔 ${profile} 原本是 ${font}，可以到 終端機 > 設定 > 描述檔 手動改"
    fi
  done < "$FONTS"
  rm -f "$FONTS"
}

starship_on() { grep -qsF 'quickly-wonderful-macos/starship.toml' "$ZSHRC"; }

apply_starship() { # --yes 或空的
  local major tmp
  major=$(sw_vers -productVersion | cut -d . -f 1)
  if [ "${TERM_PROGRAM:-}" = Apple_Terminal ] && [ "$major" -lt 26 ]; then
    die "內建的終端機要 macOS 26 以上才能正確顯示這些顏色。可以改用 bash prompt.sh simple"
  fi
  if ! find_starship || ! has_font; then
    [ -f "$HERE/apps.sh" ] || die "找不到 apps.sh，請把整個資料夾一起下載"
    /bin/bash "$HERE/apps.sh" install starship font-meslo-lg-nerd-font ${1:+"$1"} || die "需要的東西沒裝好，提示列沒有改"
    find_starship || die "找不到 starship，提示列沒有改"
  fi

  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  if [ ! -s "$CONFIG" ]; then
    tmp=$(mktemp) || die "建不了暫存檔"
    # 樣式直接用 Starship 官方的 catppuccin-powerline，只改兩個地方：
    # 不顯示毫秒；指令跑超過 45 秒不要跳桌面通知
    "$STARSHIP" preset catppuccin-powerline > "$tmp" && [ -s "$tmp" ] || { rm -f "$tmp"; die "產生樣式失敗，提示列沒有改"; }
    sed -e 's/^show_milliseconds = .*/show_milliseconds = false/' \
      -e 's/^show_notifications = .*/show_notifications = false/' "$tmp" > "$CONFIG" || { rm -f "$tmp"; die "寫入 ${CONFIG} 失敗"; }
    rm -f "$tmp"
  fi
  write_block starship
  sync
  echo "✓ 提示列換成彩色色塊了，開一個新的終端機視窗就看得到。還原：bash prompt.sh restore"
}

apply_simple() {
  write_block simple
  restore_fonts
  echo "✓ 提示列換成簡單版了，開一個新的終端機視窗就看得到。還原：bash prompt.sh restore"
}

restore() {
  local tmp now
  if [ ! -f "$ZSHRC" ] || ! grep -qxF "$BEGIN" "$ZSHRC"; then
    die "${ZSHRC} 裡沒有這支腳本加的設定，不用還原"
  fi
  now=$(date +%Y%m%d-%H%M%S)
  tmp=$(mktemp) || die "建不了暫存檔"
  without_block > "$tmp" || { rm -f "$tmp"; die "${ZSHRC} 裡的標記不成對，請手動整理，沒有改任何東西"; }
  cat "$tmp" > "$ZSHRC" || { rm -f "$tmp"; die "寫入 ${ZSHRC} 失敗"; }
  rm -f "$tmp"
  restore_fonts
  [ ! -f "$STATE/zshrc-before" ] || mv "$STATE/zshrc-before" "$STATE/zshrc-restored-$now"
  [ ! -f "$CONFIG" ] || mv "$CONFIG" "$STATE/starship-restored-$now.toml"
  echo "✓ 拿掉了，開一個新的終端機視窗就會恢復。你自己加的其他設定都還在"
  echo "  Starship 和字型還裝著，不要的話跑 bash apps.sh restore"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
case "${1:-starship} ${2:-}" in
  'starship ' | 'starship --yes') apply_starship "${2:-}" ;;
  '--yes ') apply_starship --yes ;;
  'simple ') apply_simple ;;
  'sync ') if starship_on && [ -s "$CONFIG" ]; then sync; fi ;;
  'restore ') restore ;;
  '-h ' | '--help ' | 'help ') usage ;;
  *) usage; exit 1 ;;
esac
