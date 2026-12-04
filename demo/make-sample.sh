#!/usr/bin/env bash
# make-sample.sh — build the throwaway clips, subtitles and logo the tests use.
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/lib.sh"

OUT="$VT_ROOT/demo/sample"
mkdir -p "$OUT"

note "building sample clips in $OUT"
# landscape clip with sound
ffmpeg_run -f lavfi -i "testsrc2=size=1280x720:rate=30:duration=6" \
  -f lavfi -i "sine=frequency=440:duration=6" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 128k -shortest \
  "$OUT/clip-a.mp4"
# portrait clip with sound, different size and frame rate
ffmpeg_run -f lavfi -i "testsrc2=size=720x1280:rate=25:duration=4" \
  -f lavfi -i "sine=frequency=660:duration=4" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 128k -shortest \
  "$OUT/clip-b.mp4"
# silent clip, to prove the audio edge cases are handled
ffmpeg_run -f lavfi -i "smptebars=size=960x540:rate=30:duration=3" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -an "$OUT/clip-silent.mp4"

# subtitles: Arabic first, English second
cat > "$OUT/subs.srt" <<'SRT'
1
00:00:00,500 --> 00:00:03,000
مرحبا بكم في أدوات الفيديو

2
00:00:03,200 --> 00:00:05,800
Welcome to the video toolkit
SRT

# a plain logo
font_file="$(fc-match -f '%{file}' 'DejaVu Sans:bold' 2>/dev/null || true)"
[ -n "$font_file" ] || font_file="$(fc-match -f '%{file}' sans 2>/dev/null || true)"
ffmpeg_run -f lavfi -i "color=c=#0A6E4A:s=256x256:d=1" -frames:v 1 \
  -vf "drawtext=text='VT':fontcolor=white:fontsize=96:x=(w-text_w)/2:y=(h-text_h)/2:fontfile=${font_file}" \
  "$OUT/logo.png"

for f in clip-a.mp4 clip-b.mp4 clip-silent.mp4 subs.srt logo.png; do
  [ -s "$OUT/$f" ] || die "sample file missing: $OUT/$f"
done
note "sample ready: $OUT"
ls -1 "$OUT"
