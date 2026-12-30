#!/bin/bash
# 美化終端機的提示列（zsh）。不用另外裝字型或外掛。
#
#   bash prompt.sh            彩虹版：資料夾、git 分支、三個彩色箭頭
#   bash prompt.sh simple     簡單版：資料夾名稱加一個箭頭
#   bash prompt.sh restore    拿掉，回到原本的提示列
#
# 只會在 ~/.zshrc 加一段有標記的設定。重複跑是更新那一段，不會越加越多。

BEGIN='# >>> quickly-wonderful-macos >>>'
END='# <<< quickly-wonderful-macos <<<'
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
STATE="$HOME/.quickly-wonderful-macos"

die() { echo "✗ $*" >&2; exit 1; }
usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; }

rainbow_block() {
  cat <<'ZSH'
export CLICOLOR=1
setopt AUTO_CD PROMPT_SUBST
autoload -Uz vcs_info add-zsh-hook
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' check-for-changes true
zstyle ':vcs_info:git:*' unstagedstr '*'
zstyle ':vcs_info:git:*' stagedstr '+'
zstyle ':vcs_info:git:*' formats '  %F{151}%b%F{216}%u%c%f'
zstyle ':vcs_info:git:*' actionformats '  %F{151}%b%F{216}%u%c %F{210}(%a)%f'
_qwm_precmd() {
  vcs_info_msg_0_=
  # 新 Mac 還沒裝開發工具時，執行 git 會跳出安裝視窗，所以先確認
  if [[ ${commands[git]} != /usr/bin/git ]] || /usr/bin/xcode-select -p >/dev/null 2>&1; then
    vcs_info 2>/dev/null
  fi
}
add-zsh-hook precmd _qwm_precmd
PROMPT=$'\n''%F{183}%~%f${vcs_info_msg_0_}'$'\n''%(?.%F{211}❯%F{222}❯%F{117}❯.%F{203}❯❯❯)%f '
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

apply() {
  local tmp
  mkdir -p "$STATE" || die "建不了備份資料夾：${STATE}"
  tmp=$(mktemp) || die "建不了暫存檔"
  if [ -f "$ZSHRC" ]; then
    without_block > "$tmp" || { rm -f "$tmp"; die "${ZSHRC} 裡的標記不成對，請先手動整理，沒有改任何東西"; }
    if [ ! -f "$STATE/zshrc-before" ]; then
      cp "$ZSHRC" "$STATE/zshrc-before" || { rm -f "$tmp"; die "備份失敗，沒有改任何東西"; }
      echo "✓ 已備份：${STATE}/zshrc-before"
    fi
  fi
  { echo "$BEGIN"; "$1_block"; echo "$END"; } >> "$tmp"
  # 用 cat 寫回去，.zshrc 是捷徑（symlink）也不會被換掉
  cat "$tmp" > "$ZSHRC" || { rm -f "$tmp"; die "寫入 ${ZSHRC} 失敗"; }
  rm -f "$tmp"
  echo "✓ 提示列換好了，開一個新的終端機視窗就看得到。還原：bash prompt.sh restore"
}

restore() {
  local tmp
  if [ ! -f "$ZSHRC" ] || ! grep -qxF "$BEGIN" "$ZSHRC"; then
    die "${ZSHRC} 裡沒有這支腳本加的設定，不用還原"
  fi
  tmp=$(mktemp) || die "建不了暫存檔"
  without_block > "$tmp" || { rm -f "$tmp"; die "${ZSHRC} 裡的標記不成對，請手動整理，沒有改任何東西"; }
  cat "$tmp" > "$ZSHRC" || { rm -f "$tmp"; die "寫入 ${ZSHRC} 失敗"; }
  rm -f "$tmp"
  if [ -f "$STATE/zshrc-before" ]; then
    mv "$STATE/zshrc-before" "$STATE/zshrc-restored-$(date +%Y%m%d-%H%M%S)"
  fi
  echo "✓ 拿掉了，開一個新的終端機視窗就會恢復。你自己加的其他設定都還在"
}

[ "$(uname)" = Darwin ] || die "這支只能在 Mac 上跑"
case "${1:-rainbow}" in
  rainbow | simple) apply "${1:-rainbow}" ;;
  restore) restore ;;
  -h | --help | help) usage ;;
  *) usage; exit 1 ;;
esac
