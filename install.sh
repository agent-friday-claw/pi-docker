#!/usr/bin/env bash
# One-line installer for pi-docker (macOS and Linux):
#
#   bash -c "$(curl -fsSL https://babbleon.ai/worker/install)"
#
# Clones (or updates) the pi-docker repo, then runs its ./setup, which asks for
# your API keys in the terminal, puts `pi` on your PATH and pulls the image.
# Safe to re-run.
#
# Environment:
#   PI_DOCKER_DIR   where to keep the repo (default: ~/.pi-docker, or the
#                   checkout an existing `pi` link points into)
#   PI_DOCKER_REF   branch to check out (default: main)
#   Anything else (e.g. PI_BIN_DIR) is passed through to ./setup.

# Everything is inside main, so a partly downloaded script never runs.
main() {
  set -euo pipefail
  local repo="https://github.com/agent-friday-claw/pi-docker.git"
  local ref="${PI_DOCKER_REF:-main}"
  local link="${PI_BIN_DIR:-$HOME/.local/bin}/pi"
  local B="" R="" N=""
  if [ -t 1 ]; then B=$'\e[1m'; R=$'\e[31m'; N=$'\e[0m'; fi
  die() { printf '%s✗ %s%s\n' "$R" "$1" "$N" >&2; exit 1; }

  case "$(uname -s)" in
    Darwin|Linux) ;;
    *) die "pi-docker supports macOS and Linux. On Windows, run this inside WSL." ;;
  esac
  command -v git >/dev/null 2>&1 || {
    if [ "$(uname -s)" = Darwin ]; then die "git not found. Run: xcode-select --install, then try again."
    else die "git not found. Install it (e.g. sudo apt install git), then try again."; fi
  }

  # Reuse an existing checkout if `pi` already links into one.
  local dir="${PI_DOCKER_DIR:-}"
  if [ -z "$dir" ] && [ -L "$link" ]; then
    local target; target="$(readlink "$link")"
    if [ "$(basename "$target")" = pi ] && [ -x "$(dirname "$target")/setup" ]; then
      dir="$(dirname "$target")"
    fi
  fi
  dir="${dir:-$HOME/.pi-docker}"

  if [ -d "$dir/.git" ]; then
    printf '%s==> Updating pi-docker in %s%s\n' "$B" "$dir" "$N"
    git -C "$dir" pull --ff-only --quiet || die "Couldn't update $dir (local changes?). Fix it, or set PI_DOCKER_DIR to another folder."
  elif [ -e "$dir" ]; then
    die "$dir exists but isn't a git checkout. Move it, or set PI_DOCKER_DIR to another folder."
  else
    printf '%s==> Downloading pi-docker to %s%s\n' "$B" "$dir" "$N"
    git clone --quiet --branch "$ref" "$repo" "$dir"
  fi

  # setup asks questions, so it needs the keyboard even when this script
  # was piped in (curl ... | bash).
  if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then
    exec "$dir/setup" "$@" </dev/tty
  fi
  exec "$dir/setup" "$@"
}

main "$@"
