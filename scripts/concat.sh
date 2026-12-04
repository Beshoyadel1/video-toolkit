#!/usr/bin/env bash
# concat.sh — join several videos into one, even when they differ in size or codec.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
concat.sh — دمج أكتر من فيديو في فيديو واحد / join videos into one file

  ./scripts/concat.sh -o out.mp4 a.mp4 b.mp4 c.mp4
  ./scripts/concat.sh -o out.mp4 --list clips.txt
  ./scripts/concat.sh -o out.mp4 --width 1280 --height 720 --fps 30 a.mp4 b.mp4

  -o, --output     output file (required)
      --list       text file with one input path per line
      --width      output width  (default: width of the first clip)
      --height     output height (default: height of the first clip)
      --fps        output frame rate (default 30)
  -h, --help       this text

Clips are normalised first (same size, same fps, same audio format), so a
vertical phone clip and a landscape clip can be joined. Letterboxing keeps the
whole picture; nothing is cropped.

مثال: دمج فيديوهين مختلفين في المقاس
  ./scripts/concat.sh -o final.mp4 intro.mp4 body.mp4
USAGE
}

output="" listfile="" W="" H="" FPS=30
inputs=()
while [ $# -gt 0 ]; do
  case "$1" in
    -o|--output) output="${2:-}"; shift 2 ;;
    --list)      listfile="${2:-}"; shift 2 ;;
    --width)     W="${2:-}"; shift 2 ;;
    --height)    H="${2:-}"; shift 2 ;;
    --fps)       FPS="${2:-}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    -*)          die "unknown option: $1 (try --help)" ;;
    *)           inputs+=("$1"); shift ;;
  esac
done

need_media_tools
[ -n "$output" ] || die "no output file given (-o)"
if [ -n "$listfile" ]; then
  require_file "$listfile"
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    case "$line" in \#*) continue ;; esac
    inputs+=("$line")
  done < "$listfile"
fi
[ "${#inputs[@]}" -ge 1 ] || die "no input clips given"
for f in "${inputs[@]}"; do require_file "$f"; done

first="${inputs[0]}"
if [ -z "$W" ] || [ -z "$H" ]; then
  size="$(video_size "$first")"
  [ -n "$size" ] || die "cannot read the video size of $first"
  [ -n "$W" ] || W="${size%x*}"
  [ -n "$H" ] || H="${size#*x}"
fi
is_number "$W" && is_number "$H" || die "--width and --height must be numbers"
W=$(( W / 2 * 2 )); H=$(( H / 2 * 2 ))
is_number "$FPS" || die "--fps must be a number"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/vt-concat.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
list="$tmp/list.txt"
: > "$list"

i=0
for f in "${inputs[@]}"; do
  i=$((i+1))
  out="$tmp/$(printf '%03d' "$i").mp4"
  vf="scale=${W}:${H}:force_original_aspect_ratio=decrease,pad=${W}:${H}:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,fps=${FPS}"
  d="$(duration_of "$f")"
  note "normalising $f (${d:-?}s) → ${W}x${H}@${FPS}"
  if has_stream "$f" a; then
    ffmpeg_run -i "$f" -vf "$vf" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
      -c:a aac -ar 48000 -ac 2 -b:a 160k -shortest "$out"
  else
    ffmpeg_run -i "$f" -f lavfi -t "${d:-1}" -i "anullsrc=channel_layout=stereo:sample_rate=48000" \
      -vf "$vf" -map 0:v:0 -map 1:a:0 -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
      -c:a aac -ar 48000 -ac 2 -b:a 160k -shortest "$out"
  fi
  printf "file '%s'\n" "$out" >> "$list"
done

mkdir -p "$(dirname "$output")"
ffmpeg_run -f concat -safe 0 -i "$list" -c copy -movflags +faststart "$output"
verify_output "$output" video
note "joined ${#inputs[@]} clips → $(printf '%.2f' "$(duration_of "$output")")s"
