#!/usr/bin/env bash
# gif.sh — turn a piece of a video into a good-looking GIF.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
gif.sh — تحويل جزء من فيديو لصورة متحركة GIF

  ./scripts/gif.sh -i in.mp4 -o out.gif
  ./scripts/gif.sh -i in.mp4 -o out.gif --width 640 --fps 12 -s 5 -t 4

  -i, --input      source video (required)
  -o, --output     output .gif (required)
  -s, --start      where to start (default 0)
  -t, --duration   how many seconds to take (default 5)
      --width      width in pixels, height follows (default 640)
      --fps        frames per second (default 12; 10–15 looks smooth and stays small)
  -h, --help       this text

Uses a two-pass palette, so colours do not band like a naive GIF.

مثال: 4 ثواني من الفيديو بحجم صغير
  ./scripts/gif.sh -i demo.mp4 -o demo.gif -s 3 -t 4 --width 480
USAGE
}

input="" output="" start="0" dur="5" width=640 fps=12
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)    input="${2:-}"; shift 2 ;;
    -o|--output)   output="${2:-}"; shift 2 ;;
    -s|--start)    start="${2:-}"; shift 2 ;;
    -t|--duration) dur="${2:-}"; shift 2 ;;
    --width)       width="${2:-}"; shift 2 ;;
    --fps)         fps="${2:-}"; shift 2 ;;
    -h|--help)     usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
is_number "$width" || die "--width must be a number"
is_number "$fps" || die "--fps must be a number"
start_s="$(to_seconds "$start")"
dur_s="$(to_seconds "$dur")"

mkdir -p "$(dirname "$output")"
ffmpeg_run -ss "$start_s" -t "$dur_s" -i "$input" \
  -vf "fps=${fps},scale=${width}:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=256:stats_mode=diff[p];[s1][p]paletteuse=dither=sierra2_4a" \
  -loop 0 "$output"
verify_output "$output" video
note "gif: ${width}px wide, ${fps} fps, ${dur_s}s"
