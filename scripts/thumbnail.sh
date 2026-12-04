#!/usr/bin/env bash
# thumbnail.sh — grab one frame out of a video as an image.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
thumbnail.sh — صورة من الفيديو (ثامبنيل) / grab a frame as an image

  ./scripts/thumbnail.sh -i in.mp4 -o cover.jpg
  ./scripts/thumbnail.sh -i in.mp4 -o cover.jpg --time 12 --width 1280

  -i, --input      source video (required)
  -o, --output     image file: .jpg or .png (required)
      --time       which second to grab (default 1; seconds or 1:30)
      --width      resize the image to this width (default: original)
  -h, --help       this text

مثال: صورة الغلاف من الثانية 12
  ./scripts/thumbnail.sh -i video.mp4 -o cover.jpg --time 12 --width 1280
USAGE
}

input="" output="" time=1 width=""
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)  input="${2:-}"; shift 2 ;;
    -o|--output) output="${2:-}"; shift 2 ;;
    --time)      time="${2:-}"; shift 2 ;;
    --width)     width="${2:-}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
[ -z "$width" ] || is_number "$width" || die "--width must be a number"
t="$(to_seconds "$time")"
d="$(duration_of "$input")"
awk -v t="$t" -v d="$d" 'BEGIN{exit !(t < d)}' || die "--time $time is past the end of the video (${d}s)"

mkdir -p "$(dirname "$output")"
if [ -n "$width" ]; then
  ffmpeg_run -ss "$t" -i "$input" -frames:v 1 -vf "scale=${width}:-2" -q:v 2 "$output"
else
  ffmpeg_run -ss "$t" -i "$input" -frames:v 1 -q:v 2 "$output"
fi
verify_output "$output" image
note "frame at ${t}s → $output"
