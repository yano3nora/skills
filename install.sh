#!/usr/bin/env bash
# install.sh - skills/* を Claude Code と Codex の skills ディレクトリへコピーする。
# skills/*/scripts/ 配下のコマンドは ~/.local/bin へコピーする。
# これは配布用の経路。symlink は使わない。理由: Windows の symlink は開発者モードか管理者権限が要る。
# 置き先がこの clone を指す symlink なら、skip して警告する。
# 理由: 個人の dotfiles などで clone から symlink を張る構成を、コピーで上書きしない。
# skill は既存を削除して置き換える。scripts の既存ファイルは .bak.YYYYMMDDHHMMSS に退避する。
# どちらも中身が同じなら触らない。
# bash 3.2 で書く。理由: macOS の /bin/bash と Windows の git bash の両方で動かす。
#
# Usage:
#   ./install.sh            # 全部入れる
#   ./install.sh show-me    # 名前で絞る
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# symlink の先と比べるので、物理パスにする。
SKILLS_ROOT="$(cd "$ROOT/skills" && pwd -P)"
BIN_DIR="$HOME/.local/bin"
SKILL_DIRS=("$HOME/.claude/skills" "$HOME/.codex/skills")

info() { printf '[install] %s\n' "$*"; }
warn() { printf '[install] WARN: %s\n' "$*" >&2; }
die() { printf '[install] ERROR: %s\n' "$*" >&2; exit 1; }

# $1 が、この clone の skills/ の中を指す symlink なら真。
links_to_clone() {
  local dest="$1"
  local target dir

  [[ -L "$dest" ]] || return 1
  target="$(readlink "$dest")"
  case "$target" in /*) ;; *) target="$(dirname "$dest")/$target" ;; esac
  dir="$(cd "$(dirname "$target")" 2>/dev/null && pwd -P)" || return 1
  case "$dir/$(basename "$target")" in "$SKILLS_ROOT"/*) return 0 ;; esac
  return 1
}

skip_clone_link() {
  warn "skip: $1 is a symlink to this clone. To install a copy, remove the link first."
}

place_path() {
  local src="$1"
  local dest="$2"
  local backup

  mkdir -p "$(dirname "$dest")"

  if [[ -d "$src" && -d "$dest" ]] && diff -rq "$src" "$dest" >/dev/null 2>&1; then
    info "unchanged: $dest"
    return 0
  fi
  if [[ -f "$src" && -f "$dest" ]] && cmp -s "$src" "$dest"; then
    info "unchanged: $dest"
    return 0
  fi

  # symlink も退避する。理由: dotfiles で symlink 運用している環境で、実体を消さずに切り替える。
  if [[ -e "$dest" || -L "$dest" ]]; then
    backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    info "backup: $dest -> $backup"
    mv "$dest" "$backup"
  fi

  cp -R "$src" "$dest"
  info "installed: $dest"
}

# skill は退避せず置き換える。理由: skills ディレクトリに .bak を残すと Agent が別 skill として読む。
replace_skill() {
  local src="$1"
  local dest="$2"
  local old

  mkdir -p "$(dirname "$dest")"

  # 旧版の install.sh が残した退避を消す。
  for old in "$dest".bak.*; do
    [[ -e "$old" || -L "$old" ]] || continue
    rm -rf "$old"
    info "removed: $old"
  done

  if [[ -d "$dest" && ! -L "$dest" ]] && diff -rq "$src" "$dest" >/dev/null 2>&1; then
    info "unchanged: $dest"
    return 0
  fi

  # symlink はリンクだけ消える。dotfiles 側の実体は残る。
  if [[ -e "$dest" || -L "$dest" ]]; then
    rm -rf "$dest"
  fi

  cp -R "$src" "$dest"
  info "installed: $dest"
}

install_skill() {
  local name="$1"
  local src="$ROOT/skills/$name"
  local dir script

  [[ -f "$src/SKILL.md" ]] || die "skill not found: $name"

  for dir in "${SKILL_DIRS[@]}"; do
    if links_to_clone "$dir/$name"; then
      skip_clone_link "$dir/$name"
      continue
    fi
    replace_skill "$src" "$dir/$name"
  done

  # scripts/ は skill 本体にも残す。理由: SKILL.md から相対で読めるようにしておく。
  for script in "$src"/scripts/*; do
    [[ -f "$script" ]] || continue
    if links_to_clone "$BIN_DIR/$(basename "$script")"; then
      skip_clone_link "$BIN_DIR/$(basename "$script")"
      continue
    fi
    place_path "$script" "$BIN_DIR/$(basename "$script")"
    # .cmd は PowerShell 用の入口なので実行ビットは要らない。
    case "$script" in *.cmd) ;; *) chmod +x "$BIN_DIR/$(basename "$script")" ;; esac
  done
}

names=("$@")
if [[ ${#names[@]} -eq 0 ]]; then
  for dir in "$ROOT"/skills/*/; do
    names+=("$(basename "$dir")")
  done
fi

info "root: $ROOT"
for name in "${names[@]}"; do
  install_skill "$name"
done
info "done. restart Claude Code / Codex to pick up new skills."
# Agent は習慣でこの script だけを流す。設定とログインが残ることを、ここで伝える。
info "next: config and login. Agents follow INSTALL.md from step 3: https://github.com/yano3nora/skills/blob/main/INSTALL.md"
