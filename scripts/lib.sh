#!/usr/bin/env bash
# lib.sh — shared helpers for every script in this toolkit.
# Sourced, never run directly.

set -euo pipefail

VT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export VT_ROOT

die()  { printf '\033[31m✖ %s\033[0m\n' "$*" >&2; exit 1; }
warn() { printf '\033[33m! %s\033[0m\n' "$*" >&2; }
note() { printf '· %s\n' "$*" >&2; }

need() {
  command -v "$1" >/dev/null 2>&1 || die "missing dependency: $1 — run ./setup.sh"
}

need_media_tools() { need ffmpeg; need ffprobe; }

require_file() {
  [ -n "${1:-}" ] || die "no file given"
  [ -f "$1" ] || die "file not found: $1"
  [ -s "$1" ] || die "file is empty: $1"
}

# seconds as a plain decimal
duration_of() { ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$1" 2>/dev/null || true; }

has_stream() { # file v|a
  local n
  n=$(ffprobe -v error -select_streams "${2}:0" -show_entries stream=index -of csv=p=0 "$1" 2>/dev/null | wc -l | tr -d ' ')
  [ "${n:-0}" -gt 0 ]
}

video_size() { ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$1" 2>/dev/null; }

file_size() { wc -c < "$1" | tr -d ' '; }

human_size() { awk -v b="$1" 'BEGIN{ split("B KB MB GB TB",u," "); i=1; while (b>=1024 && i<5){b/=1024;i++} printf (i==1?"%d %s":"%.1f %s"), b, u[i] }'; }

# "90", "1:30", "00:01:30" -> seconds
to_seconds() {
  local v="$1"
  [[ "$v" =~ ^[0-9]+([.][0-9]+)?$ ]] && { printf '%s' "$v"; return 0; }
  if [[ "$v" =~ ^([0-9]+):([0-5]?[0-9]):([0-5]?[0-9])([.][0-9]+)?$ ]]; then
    awk -v h="${BASH_REMATCH[1]}" -v m="${BASH_REMATCH[2]}" -v s="${BASH_REMATCH[3]}" 'BEGIN{printf "%.3f", h*3600+m*60+s}'; return 0
  fi
  if [[ "$v" =~ ^([0-9]+):([0-5]?[0-9])([.][0-9]+)?$ ]]; then
    awk -v m="${BASH_REMATCH[1]}" -v s="${BASH_REMATCH[2]}" 'BEGIN{printf "%.3f", m*60+s}'; return 0
  fi
  die "bad time value: '$v' (use 90, 1:30 or 00:01:30)"
}

is_number() { [[ "${1:-}" =~ ^[0-9]+([.][0-9]+)?$ ]]; }

# run ffmpeg, stop the script with a clear message on any failure
ffmpeg_run() {
  ffmpeg -hide_banner -loglevel error -y "$@" || die "ffmpeg failed — see the message above. No usable output was written."
}

# output must exist, be readable, and contain the stream we expect
verify_output() { # file video|audio|image
  local f="$1" kind="${2:-video}"
  [ -f "$f" ] || die "ffmpeg reported success but wrote no file: $f"
  [ -s "$f" ] || die "output is empty: $f"
  case "$kind" in
    image) ffprobe -v error -show_entries stream=width,height -of csv=p=0 "$f" >/dev/null 2>&1 || die "output is not a readable image: $f" ;;
    audio) has_stream "$f" a || die "output has no audio stream: $f" ;;
    *)     has_stream "$f" v || die "output has no video stream: $f" ;;
  esac
  if [ "$kind" != "image" ]; then
    local d; d="$(duration_of "$f")"
    [ -n "$d" ] || die "output has no duration: $f"
    awk -v d="$d" 'BEGIN{exit !(d > 0.01)}' || die "output has zero duration: $f"
  fi
  note "ok  $f  ($(human_size "$(file_size "$f")"))"
}

# path -> safe inside an ffmpeg filtergraph value
filter_path() {
  local p="$1"
  p="${p//\\/\\\\}"
  p="${p//:/\\:}"
  p="${p//\'/\\\'}"
  printf '%s' "$p"
}

# Arabic-capable font setup: repo fonts dir first, then the system
VT_FONT_DEFAULT="Noto Naskh Arabic"
vt_fonts_dir() { [ -d "$VT_ROOT/assets/fonts" ] && printf '%s' "$VT_ROOT/assets/fonts"; }

vt_font_available() {
  local font="${1:-$VT_FONT_DEFAULT}"
  command -v fc-list >/dev/null 2>&1 || return 1
  fc-list 2>/dev/null | grep -qi "${font%% *}" && return 0
  [ -n "$(vt_fonts_dir)" ] && ls "$(vt_fonts_dir)"/*.ttf >/dev/null 2>&1
}

vt_require_arabic_font() {
  vt_font_available "$1" || die "no Arabic-capable font found — run ./setup.sh (it installs Noto Naskh Arabic)"
}
