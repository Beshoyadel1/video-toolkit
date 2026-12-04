#!/usr/bin/env bash
# convert.sh — change the container/codec: mp4, mov, mkv, webm, gif, mp3, wav, m4a.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
convert.sh — تحويل صيغة الفيديو / change a video's format

  ./scripts/convert.sh -i in.mov -o out.mp4
  ./scripts/convert.sh -i in.mp4 -o out.webm
  ./scripts/convert.sh -i in.mp4 -o out.gif
  ./scripts/convert.sh -i in.mp4 -o out.mp3

  -i, --input      source file (required)
  -o, --output     output file; the extension picks the format (required)
  -q, --quality    mp4/mov/mkv: crf 0–51 (default 20, lower = better);
                   webm: crf 0–63 (default 32, lower = better)
  -h, --help       this text

Supported: mp4, mov, mkv, webm, gif, mp3, wav, m4a.

مثال: تحويل فيديو لويب
  ./scripts/convert.sh -i clip.mp4 -o clip.webm -q 30
USAGE
}

input="" output="" quality=""
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)   input="${2:-}"; shift 2 ;;
    -o|--output)  output="${2:-}"; shift 2 ;;
    -q|--quality) quality="${2:-}"; shift 2 ;;
    -h|--help)    usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
ext="${output##*.}"; ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
mkdir -p "$(dirname "$output")"

case "$ext" in
  mp4|mov|mkv)
    crf="${quality:-20}"; is_number "$crf" || die "--quality must be a number"
    ffmpeg_run -i "$input" -c:v libx264 -preset medium -crf "$crf" -pix_fmt yuv420p \
      -c:a aac -b:a 160k -movflags +faststart "$output"
    ;;
  webm)
    crf="${quality:-32}"; is_number "$crf" || die "--quality must be a number"
    ffmpeg_run -i "$input" -c:v libvpx-vp9 -crf "$crf" -b:v 0 -row-mt 1 -cpu-used 2 \
      -c:a libopus -b:a 128k "$output"
    ;;
  gif)
    exec "$VT_ROOT/scripts/gif.sh" -i "$input" -o "$output"
    ;;
  mp3|m4a|wav|aac|ogg)
    has_stream "$input" a || die "the input has no audio track to extract"
    case "$ext" in
      mp3) ffmpeg_run -i "$input" -vn -c:a libmp3lame -b:a 192k "$output" ;;
      m4a|aac) ffmpeg_run -i "$input" -vn -c:a aac -b:a 192k "$output" ;;
      wav) ffmpeg_run -i "$input" -vn -c:a pcm_s16le "$output" ;;
      ogg) ffmpeg_run -i "$input" -vn -c:a libvorbis -q:a 5 "$output" ;;
    esac
    verify_output "$output" audio
    exit 0
    ;;
  *) die "unsupported output format: .$ext (mp4, mov, mkv, webm, gif, mp3, wav, m4a)" ;;
esac
verify_output "$output" video
