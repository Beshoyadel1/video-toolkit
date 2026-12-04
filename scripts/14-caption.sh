#!/usr/bin/env bash
# caption.sh — write subtitles for a video from the speech in it (offline).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
caption.sh — ترجمة تلقائية من الكلام اللي في الفيديو / auto subtitles from speech

  ./scripts/caption.sh -i talk.mp4 -o talk.srt
  ./scripts/caption.sh -i talk.mp4 -o talk.srt --language ar --model small
  ./scripts/caption.sh -i talk.mp4 -o talk-en.srt --translate

  -i, --input      video or audio file (required)
  -o, --output     .srt file to write (required)
      --language   ar, en, it … leave empty to detect (default: detect)
      --model      tiny | base | small | medium | large-v3 (default small;
                   bigger is more accurate and slower)
      --translate  write the subtitles in English whatever the language
  -h, --help       this text

Runs on this machine with faster-whisper: no API key, nothing uploaded.
The first run downloads the model once (~500 MB for small).

مثال: ترجمة عربية تلقائية لفيديو شرح
  ./scripts/caption.sh -i lesson.mp4 -o lesson.srt --language ar --model small
USAGE
}

input="" output="" language="" model=small translate=0
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)    input="${2:-}"; shift 2 ;;
    -o|--output)   output="${2:-}"; shift 2 ;;
    --language)    language="${2:-}"; shift 2 ;;
    --model)       model="${2:-}"; shift 2 ;;
    --translate)   translate=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
need python3
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
python3 -c 'import faster_whisper' 2>/dev/null || die "faster-whisper is not installed — run ./setup.sh --with-captions"
has_stream "$input" a || die "this file has no sound to transcribe"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/vt-caption.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
note "pulling the audio out at 16 kHz mono"
ffmpeg_run -i "$input" -vn -ac 1 -ar 16000 -c:a pcm_s16le "$tmp/audio.wav"

args=(--model "$model")
[ -z "$language" ] || args+=(--language "$language")
[ "$translate" -eq 0 ] || args+=(--translate)

mkdir -p "$(dirname "$output")"
python3 "$VT_ROOT/scripts/caption.py" "$tmp/audio.wav" "$output" "${args[@]}" \
  || die "transcription failed — nothing written"

[ -s "$output" ] || die "the transcription produced an empty subtitle file (no speech found)"
grep -q -- '-->' "$output" || die "the subtitle file has no cues"
note "subtitles ready: $output ($(grep -c -- '-->' "$output") cues)"
