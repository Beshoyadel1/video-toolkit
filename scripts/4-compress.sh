#!/usr/bin/env bash
# compress.sh — make a video smaller without visibly wrecking it.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
compress.sh — تصغير حجم الفيديو / make a video file smaller

  ./scripts/compress.sh -i in.mp4 -o small.mp4
  ./scripts/compress.sh -i in.mp4 -o small.mp4 -q 28 --height 720
  ./scripts/compress.sh -i in.mp4 -o small.mp4 -q 20 -p slow

  -i, --input      source video (required)
  -o, --output     output file (required)
  -q, --crf        quality, 0 = best and biggest, 51 = worst (default 23;
                   lower is better: 18 near-lossless, 23 good, 28 small)
  -p, --preset     x264 speed: ultrafast … veryslow (default medium)
      --height     scale down to this height, width follows (e.g. 720)
      --no-audio   drop the audio track
  -h, --help       this text

مثال: فيديو صغير للواتساب
  ./scripts/compress.sh -i talk.mp4 -o talk-wa.mp4 -q 28 --height 720
USAGE
}

input="" output="" crf=23 preset=medium height="" keep_audio=1
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)  input="${2:-}"; shift 2 ;;
    -o|--output) output="${2:-}"; shift 2 ;;
    -q|--crf)    crf="${2:-}"; shift 2 ;;
    -p|--preset) preset="${2:-}"; shift 2 ;;
    --height)    height="${2:-}"; shift 2 ;;
    --no-audio)  keep_audio=0; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
is_number "$crf" || die "--crf must be a number"
awk -v c="$crf" 'BEGIN{exit !(c >= 0 && c <= 51)}' || die "--crf must be between 0 and 51"
case "$preset" in
  ultrafast|superfast|veryfast|faster|fast|medium|slow|slower|veryslow) ;;
  *) die "unknown preset: $preset (try --help)" ;;
esac
[ -z "$height" ] || is_number "$height" || die "--height must be a number"

args=(-i "$input")
[ -z "$height" ] || args+=(-vf "scale=-2:${height}")
args+=(-c:v libx264 -preset "$preset" -crf "$crf" -pix_fmt yuv420p -movflags +faststart)
if [ "$keep_audio" -eq 1 ] && has_stream "$input" a; then
  args+=(-c:a aac -b:a 128k)
else
  args+=(-an)
fi
mkdir -p "$(dirname "$output")"
ffmpeg_run "${args[@]}" "$output"
verify_output "$output" video

before="$(file_size "$input")"; after="$(file_size "$output")"
pct="$(awk -v a="$before" -v b="$after" 'BEGIN{ if (a>0) printf "%.0f", (1-b/a)*100; else print 0 }')"
note "size: $(human_size "$before") → $(human_size "$after") (${pct}% smaller)"
awk -v a="$before" -v b="$after" 'BEGIN{exit !(b < a*1.02)}' || warn "the output is not smaller than the input — try a higher -q (e.g. 28)"
