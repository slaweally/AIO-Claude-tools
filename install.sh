#!/usr/bin/env bash
# AIO-Claude-tools installer for Linux and macOS.
# One command: installs Ponytail, Graphify, Playwright CLI, TokenEconomizer, Humanizer and Headroom
# for Claude Code, registers them in the project's .claude/settings.json and adds working rules to CLAUDE.md.
#
#   curl -fsSL https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main/install.sh | bash -s -- --yes
#
# Options: --yes  --dry-run  --uninstall  --share  --without a,b  --dir PATH  --help

set -euo pipefail

RAW="https://raw.githubusercontent.com/Slaweally/AIO-Claude-tools/main"
YES=0; DRY=0; UNINSTALL=0; SHARE=0; WITHOUT=""; DIR="$PWD"

usage() {
  cat <<'EOF'
AIO-Claude-tools installer

Usage: install.sh [options]

  --yes, -y         do not ask before installing things
  --dry-run         show what would happen, change nothing
  --uninstall       remove the project entries and the CLAUDE.md block (global tools stay)
  --share           leave the new project files visible to git (default: keep them local)
  --without LIST    skip tools, comma separated: ponytail,graphify,tokeneconomizer,humanizer,headroom,playwright
  --dir PATH        project folder (default: current folder)
  --help            this text
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --yes|-y) YES=1 ;;
    --dry-run) DRY=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --share) SHARE=1 ;;
    --without) WITHOUT="${2:-}"; shift ;;
    --dir) DIR="${2:-}"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
want() { case ",$WITHOUT," in *",$1,"*) return 1 ;; esac; return 0; }

[ -d "$DIR" ] || die "folder not found: $DIR"
DIR="$(cd "$DIR" && pwd)"

ask() { # ask "question"  -> 0 if yes
  [ "$YES" = 1 ] && return 0
  if [ -r /dev/tty ]; then
    printf '%s [y/N] ' "$1" >/dev/tty
    read -r reply </dev/tty || return 1
    case "$reply" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
  fi
  die "no terminal to ask on. Run again with --yes."
}

run() { # run a command, or only print it in dry-run
  if [ "$DRY" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi
}

# --- locate the helper files (local clone, or download for the curl one-liner) ---
SRC=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "$(dirname "${BASH_SOURCE[0]}")/lib/apply.mjs" ]; then
  SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  have curl || die "curl is needed to download the installer files"
  SRC="$(mktemp -d)"
  trap 'rm -rf "$SRC"' EXIT
  mkdir -p "$SRC/lib"
  for f in apply.mjs registry.json claude-block.md; do
    curl -fsSL "$RAW/lib/$f" -o "$SRC/lib/$f" || die "could not download lib/$f"
  done
fi

# --- prerequisites ---
need_node() {
  have node && have npm && return 0
  say "Node.js is missing (needed by the installer and Playwright CLI)"
  ask "Install Node.js LTS now?" || die "Node.js is required"
  if have brew; then run brew install node
  elif have apt-get; then run sudo apt-get install -y nodejs npm
  elif have dnf; then run sudo dnf install -y nodejs npm
  elif have pacman; then run sudo pacman -S --noconfirm nodejs npm
  else die "install Node.js 18+ from https://nodejs.org and run this again"; fi
}

need_uv() {
  have uv && return 0
  say "uv (Python tool installer) is missing"
  ask "Install uv now (https://astral.sh/uv)?" || die "uv is required for Graphify and Headroom"
  if [ "$DRY" = 1 ]; then echo "[dry-run] curl -LsSf https://astral.sh/uv/install.sh | sh"; return 0; fi
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
  have uv || die "uv installed but not on PATH. Open a new terminal and run this again."
}

if [ "$UNINSTALL" = 0 ]; then
  say "Project: $DIR"
  need_node
  { want graphify || want headroom; } && need_uv

  if want graphify; then
    if have graphify; then say "Graphify: already installed"
    else say "Graphify: installing"; run uv tool install graphifyy; fi
  fi

  if want headroom; then
    if have headroom; then say "Headroom: already installed"
    else say "Headroom: installing (large download, a few minutes)"; run uv tool install --python 3.13 "headroom-ai[all]"; fi
  fi

  if want playwright; then
    if have playwright-cli; then say "Playwright CLI: already installed"
    else say "Playwright CLI: installing"; run npm install -g @playwright/cli@latest; fi
    say "Playwright CLI: adding its skill to the project"
    # The CLI edits .gitignore. Undo that unless the user asked to share, so git stays clean.
    before=""
    if [ -d "$DIR/.git" ] && [ "$SHARE" = 0 ]; then before="$(git -C "$DIR" status --porcelain -- .gitignore 2>/dev/null || true)"; fi
    if [ "$DRY" = 1 ]; then echo "[dry-run] (cd $DIR && playwright-cli install --skills)"
    else (cd "$DIR" && playwright-cli install --skills) || warn "playwright-cli install --skills failed; run it yourself in the project"; fi
    if [ "$DRY" = 0 ] && [ -d "$DIR/.git" ] && [ "$SHARE" = 0 ] && [ -z "$before" ]; then
      after="$(git -C "$DIR" status --porcelain -- .gitignore 2>/dev/null || true)"
      case "$after" in
        " M"*|"M "*) git -C "$DIR" checkout -- .gitignore ;;
        "??"*) rm -f "$DIR/.gitignore" ;;
      esac
    fi
  fi
fi

# --- project files: settings.json, CLAUDE.md, git exclusions ---
have node || { [ "$DRY" = 1 ] && warn "node missing: skipping the project step in dry-run" && exit 0; die "node not found"; }
args=(--dir "$DIR")
[ "$DRY" = 1 ] && args+=(--dry-run)
[ "$UNINSTALL" = 1 ] && args+=(--uninstall)
[ "$SHARE" = 1 ] && args+=(--share)
[ -n "$WITHOUT" ] && args+=(--without "$WITHOUT")
node "$SRC/lib/apply.mjs" "${args[@]}"

if [ "$UNINSTALL" = 0 ] && [ "$DRY" = 0 ]; then
  echo
  say "Done. Next:"
  echo "  1. Restart Claude Code in $DIR and trust the folder. It will offer to install the plugins."
  echo "     If it does not, run /plugin marketplace add <repo> and /plugin install <name> for each one (see README)."
  echo "  2. Run /graphify . once to build the knowledge graph."
  echo "  3. Check the tools any time with: headroom doctor, /tokeneconomizer:status, /ponytail-help"
fi
