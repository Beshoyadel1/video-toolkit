#!/usr/bin/env bash
# resize.sh — fit a video to a phone, a square post or a desktop screen.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
resize.sh — تغيير مقاس الفيديو للموبايل أو الديسكتوب / resize for phone or desktop

  ./scripts/resize.sh -i in.mp4 -o phone.mp4 --preset phone
  ./scripts/resize.sh -i in.mp4 -o square.mp4 --preset square --mode fill
  ./scripts/resize.sh -i in.mp4 -o custom.mp4 --width 1080 --height 1350

  -i, --input      source video (required)
  -o, --output     output file (required)
      --preset     phone (1080x1920), phone-hd (720x1280), post (1080x1350),
                   square (1080x1080), desktop-hd (1280x720), desktop (1920x1080)
      --width      custom width  (use with --height)
      --height     custom height
      --mode       pad (default, whole picture, black bars)
                   fill (fill the frame, edges cropped)
                   stretch (squash/stretch to fit, keeps nothing)
      --bg         pad colour (default black)
  -h, --help       this text

مثال: فيديو عمودي للموبايل من فيديو عريض
  ./scripts/resize.sh -i wide.mp4 -o vertical.mp4 --preset phone --mode fill
USAGE
}

input="" output="" preset="" W="" H="" mode=pad bg=black
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)  input="${2:-}"; shift 2 ;;
    -o|--output) output="${2:-}"; shift 2 ;;
    --preset)    preset="${2:-}"; shift 2 ;;
    --width)     W="${2:-}"; shift 2 ;;
    --height)    H="${2:-}"; shift 2 ;;
    --mode)      mode="${2:-}"; shift 2 ;;
    --bg)        bg="${2:-}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"

if [ -n "$preset" ]; then
  case "$preset" in
    phone)      W=1080; H=1920 ;;
    phone-hd)   W=720;  H=1280 ;;
    post)       W=1080; H=1350 ;;
    square)     W=1080; H=1080 ;;
    desktop-hd) W=1280; H=720 ;;
    desktop)    W=1920; H=1080 ;;
    *) die "unknown preset: $preset (try --help)" ;;
  esac
fi
[ -n "$W" ] && [ -n "$H" ] || die "give --preset, or both --width and --height"
is_number "$W" && is_number "$H" || die "--width and --height must be numbers"
W=$(( W / 2 * 2 )); H=$(( H / 2 * 2 ))
case "$mode" in pad|fill|stretch) ;; *) die "--mode must be pad, fill or stretch" ;; esac

case "$mode" in
  pad)     vf="scale=${W}:${H}:force_original_aspect_ratio=decrease,pad=${W}:${H}:(ow-iw)/2:(oh-ih)/2:color=${bg},setsar=1" ;;
  fill)    vf="scale=${W}:${H}:force_original_aspect_ratio=increase,crop=${W}:${H},setsar=1" ;;
  stretch) vf="scale=${W}:${H},setsar=1" ;;
esac

mkdir -p "$(dirname "$output")"
ffmpeg_run -i "$input" -vf "$vf" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
  -c:a copy "$output"
verify_output "$output" video
note "resized to ${W}x${H} (${mode}); was $(video_size "$input")"
