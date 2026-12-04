#!/usr/bin/env bash
# watermark.sh — put a logo on the video, in a corner or in the middle.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
watermark.sh — وضع لوجو على الفيديو / add a logo or watermark

  ./scripts/watermark.sh -i in.mp4 -o out.mp4 --logo logo.png
  ./scripts/watermark.sh -i in.mp4 -o out.mp4 --logo logo.png --position tr --width 0.12
  ./scripts/watermark.sh -i in.mp4 -o out.mp4 --logo logo.png --position center --opacity 0.35

  -i, --input      source video (required)
  -o, --output     output file (required)
      --logo       PNG (transparent background works best) (required)
      --position   tl | tr | bl | br | center        (default br)
      --width      logo width as a share of the video width, 0.05–0.5 (default 0.15)
      --opacity    logo opacity, 0.1–1.0             (default 1.0)
      --margin     distance from the edge in pixels  (default 24)
  -h, --help       this text

مثال: لوجو صغير تحت على اليمين
  ./scripts/watermark.sh -i clip.mp4 -o clip-logo.mp4 --logo logo.png --width 0.12
USAGE
}

input="" output="" logo="" position=br width=0.15 opacity=1.0 margin=24
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)   input="${2:-}"; shift 2 ;;
    -o|--output)  output="${2:-}"; shift 2 ;;
    --logo)       logo="${2:-}"; shift 2 ;;
    --position)   position="${2:-}"; shift 2 ;;
    --width)      width="${2:-}"; shift 2 ;;
    --opacity)    opacity="${2:-}"; shift 2 ;;
    --margin)     margin="${2:-}"; shift 2 ;;
    -h|--help)    usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
require_file "$logo"
[ -n "$output" ] || die "no output file given (-o)"
is_number "$width" || die "--width must be a number"
is_number "$opacity" || die "--opacity must be a number"
is_number "$margin" || die "--margin must be a number"
awk -v w="$width" 'BEGIN{exit !(w > 0 && w <= 0.5)}' || die "--width must be between 0.01 and 0.5"
awk -v o="$opacity" 'BEGIN{exit !(o > 0 && o <= 1)}' || die "--opacity must be between 0.01 and 1"

size="$(video_size "$input")"
vw="${size%x*}"
logo_w="$(awk -v w="$vw" -v f="$width" 'BEGIN{ n=int(w*f); if (n<16) n=16; if (n%2) n++; print n }')"

case "$position" in
  tl) x="$margin";             y="$margin" ;;
  tr) x="main_w-overlay_w-${margin}"; y="$margin" ;;
  bl) x="$margin";             y="main_h-overlay_h-${margin}" ;;
  br) x="main_w-overlay_w-${margin}"; y="main_h-overlay_h-${margin}" ;;
  center) x="(main_w-overlay_w)/2";   y="(main_h-overlay_h)/2" ;;
  *) die "--position must be tl, tr, bl, br or center" ;;
esac

mkdir -p "$(dirname "$output")"
ffmpeg_run -i "$input" -i "$logo" -filter_complex \
  "[1:v]scale=${logo_w}:-1,format=rgba,colorchannelmixer=aa=${opacity}[wm];[0:v][wm]overlay=${x}:${y}:format=auto[v]" \
  -map "[v]" -map 0:a? -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a copy "$output"
verify_output "$output" video
note "logo ${logo_w}px wide at ${position}, opacity ${opacity}"
