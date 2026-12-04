#!/usr/bin/env bash
# audio.sh — take the sound out, put sound in, mix music under a voice.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
audio.sh — الصوت: استخراج، استبدال، حذف، مزج / audio: extract, replace, remove, mix

  ./scripts/audio.sh extract -i in.mp4 -o voice.mp3
  ./scripts/audio.sh remove  -i in.mp4 -o silent.mp4
  ./scripts/audio.sh replace -i in.mp4 --audio new.mp3 -o out.mp4
  ./scripts/audio.sh mix     -i in.mp4 --audio music.mp3 -o out.mp4 --music-volume 0.2
  ./scripts/audio.sh mix     -i in.mp4 --audio music.mp3 -o out.mp4 --duck
  ./scripts/audio.sh volume  -i in.mp4 -o loud.mp4 --volume 1.6

Commands:
  extract    pull the audio track out as mp3 / m4a / wav / aac
  remove     keep the picture, delete the sound
  replace    swap the original sound for another audio file
  mix        lay music under the original sound
  volume     make the existing sound louder or quieter

Options:
  -i, --input        video (required)
  -o, --output       output file (required)
      --audio        the audio file to add (replace / mix)
      --volume       replace / volume: gain, e.g. 1.5 = louder, 0.7 = quieter (default 1.0)
      --music-volume mix: music level under the voice (default 0.25)
      --duck         mix: lower the music automatically while someone speaks
      --bitrate      extract: mp3 bitrate (default 192k)
  -h, --help         this text

مثال: موسيقى هادية تحت الكلام
  ./scripts/audio.sh mix -i talk.mp4 --audio music.mp3 -o final.mp4 --duck
USAGE
}

[ $# -ge 1 ] || { usage; exit 1; }
cmd="$1"; shift
case "$cmd" in -h|--help|help) usage; exit 0 ;; esac

input="" output="" audio="" volume="1.0" music_volume="0.25" duck=0 bitrate="192k"
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)        input="${2:-}"; shift 2 ;;
    -o|--output)       output="${2:-}"; shift 2 ;;
    --audio)           audio="${2:-}"; shift 2 ;;
    --volume)          volume="${2:-}"; shift 2 ;;
    --music-volume)    music_volume="${2:-}"; shift 2 ;;
    --duck)            duck=1; shift ;;
    --bitrate)         bitrate="${2:-}"; shift 2 ;;
    -h|--help)         usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
is_number "$volume" || die "--volume must be a number"
mkdir -p "$(dirname "$output")"

case "$cmd" in
  extract)
    has_stream "$input" a || die "this file has no audio track"
    ext="${output##*.}"; ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
    case "$ext" in
      mp3) ffmpeg_run -i "$input" -vn -c:a libmp3lame -b:a "$bitrate" "$output" ;;
      m4a|aac) ffmpeg_run -i "$input" -vn -c:a aac -b:a "$bitrate" "$output" ;;
      wav) ffmpeg_run -i "$input" -vn -c:a pcm_s16le "$output" ;;
      ogg) ffmpeg_run -i "$input" -vn -c:a libvorbis -q:a 5 "$output" ;;
      *) die "unsupported audio format: .$ext (mp3, m4a, wav, aac, ogg)" ;;
    esac
    verify_output "$output" audio
    ;;
  remove)
    ffmpeg_run -i "$input" -c:v copy -an "$output"
    verify_output "$output" video
    has_stream "$output" a && die "the output still has audio — something went wrong"
    note "sound removed, picture untouched"
    ;;
  replace)
    require_file "$audio"
    ffmpeg_run -i "$input" -i "$audio" -map 0:v:0 -map 1:a:0 -c:v copy \
      -af "volume=${volume}" -c:a aac -b:a 192k -shortest "$output"
    verify_output "$output" video
    ;;
  mix)
    require_file "$audio"
    if has_stream "$input" a; then
      if [ "$duck" -eq 1 ]; then
        fc="[0:a]asplit=2[voice][key];[1:a]volume=${music_volume}[music];[music][key]sidechaincompress=threshold=0.05:ratio=8:attack=20:release=400[ducked];[voice][ducked]amix=inputs=2:duration=first:dropout_transition=2[aout]"
      else
        fc="[0:a]volume=1.0[voice];[1:a]volume=${music_volume}[music];[voice][music]amix=inputs=2:duration=first:dropout_transition=2[aout]"
      fi
      ffmpeg_run -i "$input" -i "$audio" -filter_complex "$fc" -map 0:v:0 -map "[aout]" \
        -c:v copy -c:a aac -b:a 192k -shortest "$output"
    else
      warn "the video has no sound of its own; using the music alone"
      ffmpeg_run -i "$input" -i "$audio" -map 0:v:0 -map 1:a:0 -c:v copy \
        -af "volume=${music_volume}" -c:a aac -b:a 192k -shortest "$output"
    fi
    verify_output "$output" video
    ;;
  volume)
    has_stream "$input" a || die "this file has no audio track"
    ffmpeg_run -i "$input" -c:v copy -af "volume=${volume}" -c:a aac -b:a 192k "$output"
    verify_output "$output" video
    ;;
  *) usage; die "unknown command: $cmd" ;;
esac
