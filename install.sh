#!/bin/bash
# videots2mkv installer.
#
#   curl -fsSL https://raw.githubusercontent.com/gabe-husain/videots2mkv/main/install.sh | bash
#
# Installs the command into a bin directory already on your PATH and the
# Finder service into ~/Library/Services. No sudo, nothing outside your home
# directory. Set PREFIX=/usr/local for a system-wide install (needs sudo).

set -euo pipefail

REPO="gabe-husain/videots2mkv"
BRANCH="${BRANCH:-main}"
SERVICE="Rip VIDEO_TS to MKV.workflow"
SERVICES_DIR="$HOME/Library/Services"

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
warn() { printf '\033[33m!\033[0m %s\n' "$*"; }
ok()   { printf '\033[32m✓\033[0m %s\n' "$*"; }
die()  { printf '\033[31m✗\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || die "videots2mkv is macOS only (this is $(uname -s))."

# ------------------------------------------------------------ where to install

choose_bindir() {
  if [ -n "${PREFIX:-}" ]; then printf '%s/bin\n' "$PREFIX"; return; fi
  # Prefer a directory the user's shell already searches.
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) printf '%s\n' "$HOME/.local/bin"; return ;;
    *":$HOME/bin:"*)        printf '%s\n' "$HOME/bin";        return ;;
  esac
  printf '%s\n' "$HOME/.local/bin"
}
BINDIR="$(choose_bindir)"

# ----------------------------------------------------------------- get sources

SRC=""
CLEANUP=""
if [ -f "$(dirname "$0")/bin/videots2mkv" ]; then
  SRC="$(cd "$(dirname "$0")" && pwd)"          # running from a clone
else
  TMP="$(mktemp -d)"; CLEANUP="$TMP"
  bold "Downloading videots2mkv…"
  curl -fsSL "https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH" \
    | tar -xz -C "$TMP" || die "could not download $REPO@$BRANCH"
  SRC="$(find "$TMP" -maxdepth 1 -type d -name 'videots2mkv-*' | head -1)"
  [ -n "$SRC" ] || die "unexpected archive layout"
fi
trap '[ -n "$CLEANUP" ] && rm -rf "$CLEANUP"' EXIT

# ------------------------------------------------------------------ dependencies

echo
bold "Checking dependencies"
MISSING=0
if command -v ffmpeg >/dev/null 2>&1; then ok "ffmpeg  $(ffmpeg -version 2>/dev/null | head -1 | cut -d' ' -f3)"
else warn "ffmpeg not found — required.  brew install ffmpeg"; MISSING=1; fi

if command -v python3 >/dev/null 2>&1; then ok "python3 $(python3 -V 2>&1 | cut -d' ' -f2)"
else warn "python3 not found — required (ships with macOS developer tools: xcode-select --install)"; MISSING=1; fi

if [ -x "/Applications/MakeMKV.app/Contents/MacOS/makemkvcon" ]; then
  ok "MakeMKV (better titles, chapters and subtitles)"
else
  warn "MakeMKV not found — optional but recommended: https://makemkv.com
    Without it every disc uses the ffmpeg fallback, which cannot split
    episodes or name titles as precisely."
fi
[ "$MISSING" = 0 ] || die "install the required dependencies above, then re-run."

# ---------------------------------------------------------------------- install

echo
bold "Installing"
mkdir -p "$BINDIR"
install -m 0755 "$SRC/bin/videots2mkv"       "$BINDIR/videots2mkv"
install -m 0755 "$SRC/bin/videots2mkv-smoke" "$BINDIR/videots2mkv-smoke"
ok "command  → $BINDIR/videots2mkv"

mkdir -p "$SERVICES_DIR"
rm -rf "$SERVICES_DIR/$SERVICE"
cp -R "$SRC/services/$SERVICE" "$SERVICES_DIR/$SERVICE"
ok "service  → $SERVICES_DIR/$SERVICE"

/System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
killall Finder >/dev/null 2>&1 || true
ok "Finder services reloaded"

case ":$PATH:" in
  *":$BINDIR:"*) ;;
  *) echo
     warn "$BINDIR is not on your PATH. Add this to your shell profile:"
     printf '\n    export PATH="%s:$PATH"\n' "$BINDIR" ;;
esac

cat <<EOF

$(bold "Done.")

  Finder      right-click a DVD folder → Services → Rip VIDEO_TS to MKV
  Terminal    videots2mkv "/path/to/Some Movie"
  Self-test   videots2mkv-smoke
  Log         ~/Library/Logs/videots2mkv.log

EOF
