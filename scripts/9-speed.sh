#!/usr/bin/env bash
# speed.sh — speed a video up or slow it down, sound included and in sync.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
speed.sh — تسريع أو تبطيء الفيديو مع الصوت / change playback speed

  ./scripts/speed.sh -i in.mp4 -o fast.mp4 --speed 1.5
  ./scripts/speed.sh -i in.mp4 -o slow.mp4 --speed 0.5
  ./scripts/speed.sh -i in.mp4 -o fast.mp4 --speed 3 --mute

  -i, --input      source video (required)
  -o, --output     output file (required)
      --speed      multiplier: 2 = twice as fast, 0.5 = half speed (default 1.5)
      --mute       drop the audio instead of stretching it
  -h, --help       this text

مثال: تسريع الشرح مرة ونص
  ./scripts/speed.sh -i lesson.mp4 -o lesson-fast.mp4 --speed 1.5
USAGE
}

input="" output="" speed="1.5" mute=0
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)  input="${2:-}"; shift 2 ;;
    -o|--output) output="${2:-}"; shift 2 ;;
    --speed)     speed="${2:-}"; shift 2 ;;
    --mute)      mute=1; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
is_number "$speed" || die "--speed must be a number"
awk -v s="$speed" 'BEGIN{exit !(s >= 0.25 && s <= 8)}' || die "--speed must be between 0.25 and 8"

# atempo only accepts 0.5–2.0 per filter, so chain it
build_atempo() {
  local s="$1" out=""
  while awk -v s="$s" 'BEGIN{exit !(s > 2.0)}'; do out="${out}atempo=2.0,"; s="$(awk -v s="$s" 'BEGIN{print s/2}')"; done
  while awk -v s="$s" 'BEGIN{exit !(s < 0.5)}'; do out="${out}atempo=0.5,"; s="$(awk -v s="$s" 'BEGIN{print s/0.5}')"; done
  printf '%satempo=%s' "$out" "$s"
}

vf="setpts=PTS/${speed}"
mkdir -p "$(dirname "$output")"
if [ "$mute" -eq 1 ] || ! has_stream "$input" a; then
  ffmpeg_run -i "$input" -vf "$vf" -an -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p "$output"
else
  af="$(build_atempo "$speed")"
  ffmpeg_run -i "$input" -vf "$vf" -af "$af" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k "$output"
fi
verify_output "$output" video
note "speed x${speed}: $(printf '%.2f' "$(duration_of "$input")")s → $(printf '%.2f' "$(duration_of "$output")")s"
