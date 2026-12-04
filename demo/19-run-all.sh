#!/usr/bin/env bash
# run-all.sh — run every script against the sample clips and check the result.
# Usage: ./demo/run-all.sh        (exit code 1 if anything failed)
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/lib.sh"

S="$VT_ROOT/demo/sample"
O="$VT_ROOT/demo/out"
S2="$VT_ROOT/scripts"

[ -f "$S/clip-a.mp4" ] || "$VT_ROOT/demo/make-sample.sh" >/dev/null
rm -rf "$O"; mkdir -p "$O"

pass=0; fail=0; failed=()
check() { # name file kind [expected_min_duration]
  local name="$1" file="$2" kind="$3" want="${4:-}"
  if [ ! -s "$file" ]; then printf 'FAIL  %-22s (no output)\n' "$name"; fail=$((fail+1)); failed+=("$name"); return; fi
  case "$kind" in
    image) ffprobe -v error -show_entries stream=width,height -of csv=p=0 "$file" >/dev/null 2>&1 || { printf 'FAIL  %-22s (not an image)\n' "$name"; fail=$((fail+1)); failed+=("$name"); return; } ;;
    audio) has_stream "$file" a || { printf 'FAIL  %-22s (no audio)\n' "$name"; fail=$((fail+1)); failed+=("$name"); return; } ;;
    *)     has_stream "$file" v || { printf 'FAIL  %-22s (no video)\n' "$name"; fail=$((fail+1)); failed+=("$name"); return; } ;;
  esac
  local d; d="$(duration_of "$file")"
  if [ "$kind" != "image" ]; then
    awk -v d="${d:-0}" 'BEGIN{exit !(d > 0.2)}' || { printf 'FAIL  %-22s (zero length)\n' "$name"; fail=$((fail+1)); failed+=("$name"); return; }
  fi
  if [ -n "$want" ]; then
    awk -v d="$d" -v w="$want" 'BEGIN{exit !((d > w-0.6) && (d < w+0.6))}' || { printf 'FAIL  %-22s (length %ss, wanted ~%ss)\n' "$name" "${d}" "$want"; fail=$((fail+1)); failed+=("$name"); return; }
  fi
  printf 'PASS  %-22s %ss  %s\n' "$name" "$(printf '%.2f' "${d:-0}")" "$(human_size "$(file_size "$file")")"
  pass=$((pass+1))
}

# every script also has to answer --help
for s in "$S2"/*.sh; do
  base="$(basename "$s")"
  [ "$base" = "lib.sh" ] && continue
  if "$s" --help >/dev/null 2>&1; then printf 'PASS  %-22s --help\n' "${base%.sh}"; pass=$((pass+1));
  else printf 'FAIL  %-22s --help\n' "${base%.sh}"; fail=$((fail+1)); failed+=("${base%.sh} --help"); fi
done

"$S2/trim.sh" -i "$S/clip-a.mp4" -o "$O/trim-copy.mp4" -s 1 -t 2 --copy >/dev/null 2>&1 && check trim-copy "$O/trim-copy.mp4" video
"$S2/trim.sh" -i "$S/clip-a.mp4" -o "$O/trim-exact.mp4" -s 1.5 -e 3.5 >/dev/null 2>&1 && check trim-exact "$O/trim-exact.mp4" video 2
"$S2/concat.sh" -o "$O/concat.mp4" "$S/clip-a.mp4" "$S/clip-b.mp4" "$S/clip-silent.mp4" >/dev/null 2>&1 && check concat "$O/concat.mp4" video 13
"$S2/compress.sh" -i "$S/clip-a.mp4" -o "$O/compress.mp4" -q 30 --height 480 >/dev/null 2>&1 && check compress "$O/compress.mp4" video 6
"$S2/convert.sh" -i "$S/clip-a.mp4" -o "$O/convert.webm" -q 40 >/dev/null 2>&1 && check convert-webm "$O/convert.webm" video 6
"$S2/convert.sh" -i "$S/clip-a.mp4" -o "$O/convert.gif" >/dev/null 2>&1 && check convert-gif "$O/convert.gif" video 5
"$S2/gif.sh" -i "$S/clip-a.mp4" -o "$O/gif.gif" -s 1 -t 3 --width 480 --fps 10 >/dev/null 2>&1 && check gif "$O/gif.gif" video 3
"$S2/subtitles.sh" -i "$S/clip-a.mp4" -o "$O/subs-burn.mp4" -s "$S/subs.srt" --size 40 >/dev/null 2>&1 && check subtitles-file "$O/subs-burn.mp4" video 6
"$S2/subtitles.sh" -i "$S/clip-a.mp4" -o "$O/subs-text.mp4" --text "عيد ميلاد سعيد يا بيشوي" --position center --size 64 >/dev/null 2>&1 && check subtitles-text "$O/subs-text.mp4" video 6
"$S2/audio.sh" extract -i "$S/clip-a.mp4" -o "$O/voice.mp3" >/dev/null 2>&1 && check audio-extract "$O/voice.mp3" audio 6
"$S2/audio.sh" remove -i "$S/clip-a.mp4" -o "$O/mute.mp4" >/dev/null 2>&1 && check audio-remove "$O/mute.mp4" video 6
"$S2/audio.sh" replace -i "$S/clip-a.mp4" --audio "$O/voice.mp3" -o "$O/audio-replace.mp4" >/dev/null 2>&1 && check audio-replace "$O/audio-replace.mp4" video 6
"$S2/audio.sh" mix -i "$S/clip-a.mp4" --audio "$O/voice.mp3" -o "$O/audio-mix.mp4" --duck >/dev/null 2>&1 && check audio-mix "$O/audio-mix.mp4" video 6
"$S2/audio.sh" volume -i "$S/clip-a.mp4" -o "$O/audio-volume.mp4" --volume 1.5 >/dev/null 2>&1 && check audio-volume "$O/audio-volume.mp4" video 6
"$S2/speed.sh" -i "$S/clip-a.mp4" -o "$O/speed.mp4" --speed 1.5 >/dev/null 2>&1 && check speed "$O/speed.mp4" video 4
"$S2/resize.sh" -i "$S/clip-a.mp4" -o "$O/resize-phone.mp4" --preset phone >/dev/null 2>&1 && check resize-phone "$O/resize-phone.mp4" video 6
"$S2/resize.sh" -i "$S/clip-a.mp4" -o "$O/resize-fill.mp4" --preset square --mode fill >/dev/null 2>&1 && check resize-fill "$O/resize-fill.mp4" video 6
"$S2/watermark.sh" -i "$S/clip-a.mp4" -o "$O/watermark.mp4" --logo "$S/logo.png" --position tr --width 0.12 >/dev/null 2>&1 && check watermark "$O/watermark.mp4" video 6
"$S2/thumbnail.sh" -i "$S/clip-a.mp4" -o "$O/cover.jpg" --time 2 --width 640 >/dev/null 2>&1 && check thumbnail "$O/cover.jpg" image
"$S2/info.sh" "$S/clip-a.mp4" >/dev/null 2>&1 && { printf 'PASS  %-22s info\n' info; pass=$((pass+1)); }

# failure paths: these must exit non-zero instead of writing a broken file
fails_loudly() { # name, command...
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then printf 'FAIL  %-22s (should have refused)\n' "$name"; fail=$((fail+1)); failed+=("$name")
  else printf 'PASS  %-22s refused, as it should\n' "$name"; pass=$((pass+1)); fi
}
fails_loudly guard-missing-input "$S2/trim.sh" -i "$S/nope.mp4" -o "$O/x.mp4" -s 1 -t 2
fails_loudly guard-bad-time "$S2/trim.sh" -i "$S/clip-a.mp4" -o "$O/x.mp4" -s "banana" -t 2
fails_loudly guard-past-end "$S2/trim.sh" -i "$S/clip-a.mp4" -o "$O/x.mp4" -s 99 -t 2
fails_loudly guard-no-audio "$S2/audio.sh" extract -i "$S/clip-silent.mp4" -o "$O/x.mp3"
fails_loudly guard-unknown-format "$S2/convert.sh" -i "$S/clip-a.mp4" -o "$O/x.xyz"

echo
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ] || { printf 'failed: %s\n' "${failed[*]}"; exit 1; }
