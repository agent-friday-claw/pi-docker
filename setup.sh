#!/usr/bin/env bash
# One-time setup for the pi-docker launcher.
#
#   ./setup.sh              set up API keys, install `pi` on your PATH, pull the image
#   ./setup.sh --uninstall  remove the `pi` link and the PATH line this script added
#
# Safe to re-run: keys that are already set are kept, and nothing is added twice.
#
# What it does:
#   1. Checks that Docker is installed and running.
#   2. Creates .env (next to this script) from .env.example and asks for your
#      API keys. Press Enter to skip any of them; you can also log in with a
#      subscription later with /login inside Pi.
#   3. Makes ./pi executable and links it as ~/.local/bin/pi (or $PI_BIN_DIR/pi).
#   4. Adds that directory to your PATH in your shell's startup file if needed.
#   5. Pulls the minimal image so the first start is quick.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER="$REPO_DIR/pi"
ENV_FILE="$REPO_DIR/.env"
ENV_EXAMPLE="$REPO_DIR/.env.example"
BIN_DIR="${PI_BIN_DIR:-$HOME/.local/bin}"
LINK="$BIN_DIR/pi"
IMAGE="ghcr.io/agent-friday-claw/pi-docker"
MARK_BEGIN="# >>> pi-docker >>>"
MARK_END="# <<< pi-docker <<<"

# Provider keys offered during setup: "VAR|description"
PROVIDERS=(
  "ANTHROPIC_API_KEY|Anthropic Claude (recommended)"
  "OPENAI_API_KEY|OpenAI"
  "GEMINI_API_KEY|Google Gemini"
)

if [ -t 1 ]; then
  B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; D=$'\e[2m'; N=$'\e[0m'
else
  B=; G=; Y=; R=; D=; N=
fi
step() { printf '\n%s==> %s%s\n' "$B" "$1" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$1"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$1"; }
die()  { printf '  %s✗ %s%s\n' "$R" "$1" "$N" >&2; exit 1; }

# The startup file that puts BIN_DIR on PATH for the user's login shell.
rc_file() {
  case "$(basename "${SHELL:-bash}")" in
    zsh)  echo "${ZDOTDIR:-$HOME}/.zshrc" ;;
    fish) echo "$HOME/.config/fish/conf.d/pi-docker.fish" ;;
    bash)
      # macOS Terminal opens login shells, which read .bash_profile, not .bashrc
      if [ "$(uname)" = Darwin ]; then echo "$HOME/.bash_profile"; else echo "$HOME/.bashrc"; fi ;;
    *)    echo "$HOME/.profile" ;;
  esac
}

remove_rc_block() {
  local rc="$1"
  [ -f "$rc" ] || return 0
  if [[ "$rc" == */conf.d/pi-docker.fish ]]; then rm -f "$rc"; return 0; fi
  grep -qF "$MARK_BEGIN" "$rc" || return 0
  local tmp; tmp="$(mktemp)"
  awk -v b="$MARK_BEGIN" -v e="$MARK_END" '$0==b{skip=1;next} $0==e{skip=0;next} !skip' "$rc" > "$tmp"
  cat "$tmp" > "$rc"; rm -f "$tmp"
}

# ---------------------------------------------------------------- uninstall
if [ "${1:-}" = "--uninstall" ]; then
  step "Uninstalling"
  if [ -L "$LINK" ]; then rm -f "$LINK"; ok "Removed $LINK"; else ok "No link at $LINK"; fi
  for rc in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile" \
            "$HOME/.config/fish/conf.d/pi-docker.fish"; do
    remove_rc_block "$rc"
  done
  ok "Removed the pi-docker PATH lines from your shell startup files"
  echo "  Your .env and ~/.pi (settings, sessions) were left alone."
  exit 0
elif [ -n "${1:-}" ]; then
  sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 1
fi

printf '%sSetting up pi-docker%s %s(%s)%s\n' "$B" "$N" "$D" "$REPO_DIR" "$N"

# ---------------------------------------------------------------- 1. docker
step "Checking Docker"
command -v docker >/dev/null 2>&1 || die "Docker not found. Install Docker Desktop (or Docker Engine) and re-run ./setup.sh"
if docker info >/dev/null 2>&1; then
  ok "Docker is installed and running"
  DOCKER_UP=1
else
  warn "Docker is installed but not running (or you lack permission). Start it before running pi."
  DOCKER_UP=0
fi

# ---------------------------------------------------------------- 2. .env
step "API keys (.env)"
if [ ! -f "$ENV_FILE" ]; then
  cp "$ENV_EXAMPLE" "$ENV_FILE"
  ok "Created .env from .env.example"
fi
chmod 600 "$ENV_FILE"

# Current value of VAR in .env (uncommented lines only), or empty.
env_get() { sed -n "s/^[[:space:]]*$1=//p" "$ENV_FILE" | tail -n 1; }
is_placeholder() { [ -z "$1" ] || [[ "$1" == *... ]]; }

# Set VAR=VALUE, replacing an existing (possibly commented) line, else append.
# An empty VALUE comments the line out so placeholders aren't passed to Pi.
env_set() {
  local tmp; tmp="$(mktemp)"
  VAR="$1" VAL="$2" awk '
    BEGIN { v = ENVIRON["VAR"]; val = ENVIRON["VAL"] }
    !done && $0 ~ "^[[:space:]]*#?[[:space:]]*" v "=" {
      if (val == "") { sub(/^[[:space:]]*#?[[:space:]]*/, "# "); print }
      else print v "=" val
      done = 1; next
    }
    { print }
    END { if (!done && val != "") print v "=" val }
  ' "$ENV_FILE" > "$tmp"
  cat "$tmp" > "$ENV_FILE"; rm -f "$tmp"
}

have_key=0
for entry in "${PROVIDERS[@]}"; do
  var="${entry%%|*}"; desc="${entry#*|}"
  cur="$(env_get "$var")"
  if ! is_placeholder "$cur"; then
    ok "$var already set (${cur:0:7}…)"; have_key=1; continue
  fi
  if [ -t 0 ]; then
    printf '  %s %s(%s, Enter to skip)%s: ' "$var" "$D" "$desc" "$N"
    read -rs val || val=""; echo
  else
    val=""
  fi
  val="$(printf '%s' "$val" | tr -d '[:space:]')"
  env_set "$var" "$val"
  if [ -n "$val" ]; then ok "Saved $var"; have_key=1; fi
done
[ "$have_key" = 1 ] || warn "No API key set. Use /login inside Pi for a subscription, or edit $ENV_FILE later."

# ---------------------------------------------------------------- 3. link
step "Installing the pi command"
chmod +x "$LAUNCHER"
mkdir -p "$BIN_DIR"
if [ -e "$LINK" ] && [ ! -L "$LINK" ]; then
  die "$LINK exists and is not a symlink (a native Pi install?). Move it, or re-run with PI_BIN_DIR=<other dir>."
fi
ln -sfn "$LAUNCHER" "$LINK"
ok "Linked $LINK -> $LAUNCHER"

# ---------------------------------------------------------------- 4. PATH
step "Checking PATH"
RC="$(rc_file)"
case ":$PATH:" in
  *":$BIN_DIR:"*) ok "$BIN_DIR is already on your PATH"; NEED_RELOAD=0 ;;
  *)
    remove_rc_block "$RC"
    mkdir -p "$(dirname "$RC")"
    if [[ "$RC" == *.fish ]]; then
      printf 'fish_add_path -g %q\n' "$BIN_DIR" > "$RC"
    else
      printf '\n%s\nexport PATH="%s:$PATH"\n%s\n' "$MARK_BEGIN" "$BIN_DIR" "$MARK_END" >> "$RC"
    fi
    ok "Added $BIN_DIR to PATH in $RC"
    NEED_RELOAD=1 ;;
esac

# Warn if another `pi` (e.g. a native npm install) comes first on PATH.
# (When we just added BIN_DIR, it goes at the front, so ours wins.)
if [ "$NEED_RELOAD" = 0 ]; then
  hash -r
  first="$(type -P pi 2>/dev/null || true)"
  if [ -n "$first" ] && [ "$first" != "$LINK" ]; then
    warn "Another pi is earlier on your PATH: $first"
    warn "Typing 'pi' will run that one. Remove it, or put $BIN_DIR earlier on PATH."
  fi
fi

# ---------------------------------------------------------------- 5. image
if [ "$DOCKER_UP" = 1 ]; then
  step "Pulling the image (once; later starts only fetch updates)"
  docker pull "$IMAGE:latest" || warn "Pull failed; pi will retry when it starts."
fi

# ---------------------------------------------------------------- done
printf '\n%s%sDone!%s ' "$B" "$G" "$N"
if [ "$NEED_RELOAD" = 1 ]; then
  printf 'Open a new terminal (or run: %ssource %s%s), then:\n' "$B" "$RC" "$N"
else
  printf 'Now:\n'
fi
cat <<EOF

  cd ~/some-project
  pi                     ${D}# start the agent in that folder${N}
  pi --flavour scratch   ${D}# Scratch game tooling${N}

  Keys live in $ENV_FILE (re-run ./setup.sh to add more).
  To update the launcher later: git -C "$REPO_DIR" pull
EOF
