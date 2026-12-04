#!/usr/bin/env bash
# setup.sh — install everything this toolkit needs, then check that it works.
# Run it once on a new machine:  ./setup.sh
# Add --with-captions for offline auto subtitles (downloads a speech model).
# Add --check to only verify what is already installed.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WITH_CAPTIONS=0
CHECK_ONLY=0
SKIP_REMOTION=0

for arg in "$@"; do
  case "$arg" in
    --with-captions) WITH_CAPTIONS=1 ;;
    --check)         CHECK_ONLY=1 ;;
    --no-remotion)   SKIP_REMOTION=1 ;;
    -h|--help)
      sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

green() { printf '\033[32m%s\033[0m\n' "$*"; }
red()   { printf '\033[31m%s\033[0m\n' "$*"; }
warn()  { printf '\033[33m! %s\033[0m\n' "$*"; }
step()  { printf '\n\033[1m▸ %s\033[0m\n' "$*"; }
have()  { command -v "$1" >/dev/null 2>&1; }

SUDO=""
if [ "$(id -u)" -ne 0 ] && have sudo && sudo -n true 2>/dev/null; then SUDO="sudo"; fi

PM=""
if have apt-get; then PM=apt
elif have dnf; then PM=dnf
elif have pacman; then PM=pacman
elif have brew; then PM=brew
fi

pkg() { # install one or more system packages
  [ "${#@}" -gt 0 ] || return 0
  case "$PM" in
    apt)    $SUDO apt-get update -qq && $SUDO apt-get install -y "$@" ;;
    dnf)    $SUDO dnf install -y "$@" ;;
    pacman) $SUDO pacman -S --noconfirm "$@" ;;
    brew)   brew install "$@" ;;
    *)      warn "no package manager found — install by hand: $*"; return 1 ;;
  esac
}

missing_required=()

# ── 1. ffmpeg ────────────────────────────────────────────────────────────────
step "ffmpeg (cutting, converting, subtitles, audio)"
if have ffmpeg && have ffprobe; then
  if ffmpeg -hide_banner -filters 2>/dev/null | grep -q ' subtitles '; then
    green "ffmpeg ok — $(ffmpeg -version 2>/dev/null | head -1)"
  else
    red "this ffmpeg has no subtitles/libass support — Arabic captions will not work"
    warn "install a full build: apt install ffmpeg / brew install ffmpeg"
    missing_required+=(ffmpeg-libass)
  fi
else
  if [ "$CHECK_ONLY" -eq 1 ]; then red "ffmpeg missing"; missing_required+=(ffmpeg)
  else
    echo "installing ffmpeg…"
    case "$PM" in
      apt) pkg ffmpeg ;;
      dnf) $SUDO dnf install -y ffmpeg || { $SUDO dnf install -y epel-release && $SUDO dnf install -y ffmpeg; } ;;
      pacman) pkg ffmpeg ;;
      brew) pkg ffmpeg ;;
      *) warn "install ffmpeg yourself from https://ffmpeg.org/download.html" ;;
    esac
    have ffmpeg && green "ffmpeg installed" || { red "ffmpeg still missing"; missing_required+=(ffmpeg); }
  fi
fi

# ── 2. Node.js for the Remotion starter ──────────────────────────────────────
step "Node.js 18+ (animated intro/outro with Remotion)"
node_ok=0
if have node; then
  node_major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
  [ "${node_major:-0}" -ge 18 ] && node_ok=1
fi
if [ "$node_ok" -eq 1 ]; then
  green "node ok — v$(node -v | tr -d v), npm $(npm -v)"
else
  if [ "$CHECK_ONLY" -eq 1 ]; then red "node 18+ missing"; missing_required+=(node)
  else
    echo "installing Node.js 22…"
    if [ "$PM" = brew ]; then
      pkg node
    elif [ -n "$SUDO" ] || [ "$(id -u)" -eq 0 ]; then
      curl -fsSL https://deb.nodesource.com/setup_22.x | $SUDO bash - >/dev/null 2>&1 && pkg nodejs
    else
      warn "no sudo: install Node 18+ from https://nodejs.org or with nvm, then re-run ./setup.sh"
    fi
    have node && [ "$(node -p 'process.versions.node.split(".")[0]')" -ge 18 ] && green "node installed" || { red "node 18+ still missing"; missing_required+=(node); }
  fi
fi

# ── 3. Fonts: Arabic must render shaped and joined ───────────────────────────
step "Arabic fonts (Noto Naskh Arabic, Cairo)"
font_ok=0
if have fc-list && fc-list 2>/dev/null | grep -qi 'Noto Naskh Arabic'; then
  font_ok=1
  green "Noto Naskh Arabic ok — $(fc-match -f '%{file}' 'Noto Naskh Arabic')"
fi
if [ "$font_ok" -eq 0 ] && [ "$CHECK_ONLY" -eq 0 ]; then
  case "$PM" in
    apt) pkg fonts-noto-core fonts-noto-color-emoji >/dev/null ;;
    dnf) pkg google-noto-sans-arabic-fonts >/dev/null ;;
    pacman) pkg noto-fonts >/dev/null ;;
    brew) pkg font-noto-naskh-arabic >/dev/null ;;
  esac
  if ! (have fc-list && fc-list 2>/dev/null | grep -qi 'Noto Naskh Arabic'); then
    echo "downloading the fonts into ~/.local/share/fonts…"
    mkdir -p "$HOME/.local/share/fonts"
    curl -fsSL -o "$HOME/.local/share/fonts/NotoNaskhArabic.ttf" \
      "https://raw.githubusercontent.com/google/fonts/main/ofl/notonaskharabic/NotoNaskhArabic%5Bwght%5D.ttf" || warn "could not download Noto Naskh Arabic"
    curl -fsSL -o "$HOME/.local/share/fonts/Cairo.ttf" \
      "https://raw.githubusercontent.com/google/fonts/main/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf" || warn "could not download Cairo"
    have fc-cache && fc-cache -f >/dev/null 2>&1
  fi
  have fc-list && fc-list 2>/dev/null | grep -qi 'Noto Naskh Arabic' && green "Arabic fonts installed" || { red "Arabic font missing"; missing_required+=(arabic-font); }
elif [ "$font_ok" -eq 0 ]; then
  red "Arabic font missing"; missing_required+=(arabic-font)
fi

# ── 4. ImageMagick, for preparing logos and stills ───────────────────────────
step "ImageMagick (preparing logos, quick image work)"
if have magick || have convert; then
  green "ImageMagick ok"
elif [ "$CHECK_ONLY" -eq 1 ]; then
  warn "ImageMagick missing (optional)"
else
  case "$PM" in
    apt) pkg imagemagick >/dev/null ;;
    dnf|pacman|brew) pkg imagemagick >/dev/null 2>&1 || true ;;
  esac
  have magick || have convert && green "ImageMagick installed" || warn "ImageMagick not installed (optional)"
fi

# ── 5. Python + faster-whisper, for subtitles written from speech ────────────
step "Auto subtitles (faster-whisper, optional)"
if [ "$WITH_CAPTIONS" -eq 1 ] || [ "$CHECK_ONLY" -eq 1 ]; then
  if ! have python3; then
    if [ "$CHECK_ONLY" -eq 1 ]; then red "python3 missing"; missing_required+=(python3)
    else pkg python3 python3-pip >/dev/null; fi
  fi
  if have python3; then
    if python3 -c 'import faster_whisper' 2>/dev/null; then
      green "faster-whisper ok"
    elif [ "$CHECK_ONLY" -eq 1 ]; then
      warn "faster-whisper missing (only needed for ./scripts/caption.sh)"
    else
      echo "installing faster-whisper (about 200 MB)…"
      python3 -m pip install --quiet --upgrade pip >/dev/null 2>&1
      python3 -m pip install --quiet faster-whisper && green "faster-whisper installed" \
        || warn "faster-whisper failed to install — caption.sh will not run, everything else still works"
    fi
  fi
else
  echo "skipped (pass --with-captions to install it)"
fi

# ── 6. Remotion packages ─────────────────────────────────────────────────────
step "Remotion starter packages"
if [ "$SKIP_REMOTION" -eq 1 ]; then
  echo "skipped (--no-remotion)"
elif [ "$CHECK_ONLY" -eq 1 ]; then
  [ -d "$ROOT/remotion/node_modules" ] && green "remotion packages ok" || warn "remotion packages not installed (cd remotion && npm install)"
elif [ "$node_ok" -eq 1 ]; then
  ( cd "$ROOT/remotion" && npm install --no-audit --no-fund --loglevel=error ) \
    && green "remotion packages installed" || { red "npm install failed in remotion/"; missing_required+=(remotion); }
else
  warn "skipped: node 18+ is required"
fi

# ── 7. Smoke test: run the real tools on a real clip ─────────────────────────
step "Checking the scripts end to end"
if [ "$CHECK_ONLY" -eq 0 ] && have ffmpeg; then
  if "$ROOT/demo/make-sample.sh" >/dev/null 2>&1; then
    tmp="$(mktemp -d)"
    if "$ROOT/scripts/trim.sh" -i "$ROOT/demo/sample/clip-a.mp4" -o "$tmp/t.mp4" -s 1 -t 2 >/dev/null 2>&1 \
       && "$ROOT/scripts/subtitles.sh" -i "$tmp/t.mp4" -o "$tmp/s.mp4" --text "اختبار عربي" >/dev/null 2>&1; then
      green "smoke test ok — trim and Arabic text burn both worked"
    else
      red "smoke test failed — run ./demo/run-all.sh to see which step"
      missing_required+=(smoke-test)
    fi
    rm -rf "$tmp"
  else
    red "could not build the sample clips"
  fi
fi

echo
if [ "${#missing_required[@]}" -eq 0 ]; then
  green "everything the toolkit needs is installed."
  echo "next:  ./demo/run-all.sh      run every tool on the sample clips"
  echo "       ./demo/record-demo.sh   record the demo video"
else
  red "still missing: ${missing_required[*]}"
  exit 1
fi
