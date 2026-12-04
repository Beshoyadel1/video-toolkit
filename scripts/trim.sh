#!/usr/bin/env bash
# trim.sh — cut one section out of a video.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
trim.sh — قص جزء من فيديو / cut one section out of a video

  ./scripts/trim.sh -i in.mp4 -o out.mp4 -s 00:00:10 -e 00:00:25
  ./scripts/trim.sh -i in.mp4 -o out.mp4 -s 90 -t 15
  ./scripts/trim.sh -i in.mp4 -o out.mp4 -s 90 -t 15 --copy

  -i, --input      source video (required)
  -o, --output     output file (required)
  -s, --start      start time: seconds, 1:30 or 00:01:30 (default 0)
  -e, --end        end time, same formats as --start
  -t, --duration   length to keep; use instead of --end
      --copy       stream copy instead of re-encoding: instant and lossless,
                   but the cut lands on the nearest keyframe, so the clip can
                   start earlier or later than asked
  -h, --help       this text

Default re-encodes and cuts on the exact frame, so the clip is exactly the
length you asked for.

مثال: من الدقيقة 1 خُد 15 ثانية بالظبط
  ./scripts/trim.sh -i clip.mp4 -o part.mp4 -s 60 -t 15
USAGE
}

input="" output="" start="0" end="" dur="" copy=0
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)    input="${2:-}"; shift 2 ;;
    -o|--output)   output="${2:-}"; shift 2 ;;
    -s|--start)    start="${2:-}"; shift 2 ;;
    -e|--end)      end="${2:-}"; shift 2 ;;
    -t|--duration) dur="${2:-}"; shift 2 ;;
    --copy)        copy=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
[ -z "$end" ] || [ -z "$dur" ] || die "use either --end or --duration, not both"

src_dur="$(duration_of "$input")"
[ -n "$src_dur" ] || die "cannot read the duration of $input"

start_s="$(to_seconds "$start")"
if [ -n "$dur" ]; then
  dur_s="$(to_seconds "$dur")"
elif [ -n "$end" ]; then
  end_s="$(to_seconds "$end")"
  dur_s="$(awk -v e="$end_s" -v s="$start_s" 'BEGIN{printf "%.3f", e-s}')"
  awk -v d="$dur_s" 'BEGIN{exit !(d > 0)}' || die "end time is before start time"
else
  die "give --end or --duration"
fi
awk -v d="$dur_s" 'BEGIN{exit !(d > 0)}' || die "duration must be greater than zero"

awk -v s="$start_s" -v d="$src_dur" 'BEGIN{exit !(s < d)}' || die "start ($start) is past the end of the video ($(printf '%.1f' "$src_dur")s)"
if awk -v s="$start_s" -v l="$dur_s" -v d="$src_dur" 'BEGIN{exit !(s+l > d+0.5)}'; then
  dur_s="$(awk -v s="$start_s" -v d="$src_dur" 'BEGIN{printf "%.3f", d-s}')"
  warn "the requested section runs past the end; keeping $(printf '%.2f' "$dur_s")s"
fi

mkdir -p "$(dirname "$output")"
if [ "$copy" -eq 1 ]; then
  ffmpeg_run -ss "$start_s" -i "$input" -t "$dur_s" -map 0 -c copy -avoid_negative_ts make_zero "$output"
  got="$(duration_of "$output")"
  awk -v g="${got:-0}" -v w="$dur_s" 'BEGIN{exit !(g > w+0.4 || g < w-0.4)}' && \
    warn "copy mode landed on a keyframe: asked for ${dur_s}s, got $(printf '%.2f' "${got:-0}")s — drop --copy for an exact cut"
else
  ffmpeg_run -ss "$start_s" -i "$input" -t "$dur_s" \
    -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k "$output"
fi
verify_output "$output" video
note "kept $(printf '%.2f' "$(duration_of "$output")")s from $(printf '%.2f' "$start_s")s"
