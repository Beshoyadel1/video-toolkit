#!/usr/bin/env bash
# record-demo.sh — record a demo video of the real tools running in a real terminal.
# Needs a Linux box with Xvfb, scrot and xfce4-terminal (the recording rig only;
# the tools themselves need none of that).
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/lib.sh"

OUT="$VT_ROOT/demo/video"
FR="$OUT/frames"
DISP=":99"

for c in Xvfb scrot xfce4-terminal xdotool; do command -v "$c" >/dev/null 2>&1 || die "the recorder needs $c (install it or skip the video)"; done

note "building the sample clips"
"$VT_ROOT/demo/make-sample.sh" >/dev/null
rm -rf "$VT_ROOT/demo/out" "$OUT"; mkdir -p "$VT_ROOT/demo/out" "$FR"

pkill -f "Xvfb $DISP" 2>/dev/null || true; sleep 1
Xvfb "$DISP" -screen 0 1600x900x24 >/dev/null 2>&1 &
XVFB_PID=$!
sleep 2

export VT_ROOT
export MARKERS="$OUT/markers.tsv"
export DONE="$OUT/done"
: > "$MARKERS"

note "opening the terminal"
DISPLAY="$DISP" xfce4-terminal --geometry=166x46+0+0 --hide-menubar --hide-toolbar \
  --hide-scrollbar --font="DejaVu Sans Mono 15" --command="$VT_ROOT/demo/session.sh" \
  >/dev/null 2>&1 &
TERM_PID=$!
sleep 8

# the whole X screen; the terminal is opened at 0,0 and fills most of it
W=1600; H=900; X=0; Y=0
note "recording ${W}x${H} at ${X},${Y}"

note "capturing the screen"
n=0
(
  while [ ! -f "$OUT/stop" ]; do
    n=$((n+1))
    f="$(printf '%s/%05d.png' "$FR" "$n")"
    DISPLAY="$DISP" scrot -o "$f" 2>/dev/null
    printf '%s\t%s\n' "$f" "$(date +%s.%N)" >> "$OUT/stamps.tsv"
  done
) &
CAP_PID=$!

for _ in $(seq 1 400); do [ -f "$DONE" ] && break; sleep 1; done
[ -f "$DONE" ] || warn "the session did not finish in time; keeping what was recorded"
sleep 1
touch "$OUT/stop"
wait "$CAP_PID" 2>/dev/null || true
kill "$XVFB_PID" 2>/dev/null || true
kill "$TERM_PID" 2>/dev/null || true

frames="$(wc -l < "$OUT/stamps.tsv" | tr -d ' ')"
[ "${frames:-0}" -gt 50 ] || die "only $frames frames captured — nothing to build"
note "captured $frames frames"

# each frame lasts until the next one, so the video keeps the real timing
base="$(head -1 "$OUT/stamps.tsv" | cut -f2)"
awk -F'\t' -v last="$frames" '
  { ts[NR] = $2 ; path[NR] = $1 }
  END {
    for (i = 1; i <= last; i++) {
      d = (i < last) ? ts[i+1] - ts[i] : 0.12
      if (d <= 0.01) d = 0.04
      if (d > 1.0) d = 1.0
      print "file \x27" path[i] "\x27"
      printf "duration %.3f\n", d
    }
    print "file \x27" path[last] "\x27"
  }' "$OUT/stamps.tsv" > "$OUT/frames.txt"

ffmpeg_run -f concat -safe 0 -i "$OUT/frames.txt" -fps_mode vfr \
  -vf "crop=${W}:${H}:${X}:${Y},scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2:color=black" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p "$OUT/screen.mp4"
verify_output "$OUT/screen.mp4" video

# Arabic captions, one per chapter, timed from the markers the session wrote
note "writing the chapter captions"
awk -F'\t' -v base="$base" -v last_ts="$(tail -1 "$OUT/stamps.tsv" | cut -f2)" '
  function fmt(s,  h,m,sec,ms) {
    if (s < 0) s = 0
    ms = int(s*1000 + 0.5)
    h = int(ms/3600000); ms -= h*3600000
    m = int(ms/60000);   ms -= m*60000
    sec = int(ms/1000);  ms -= sec*1000
    return sprintf("%02d:%02d:%02d,%03d", h, m, sec, ms)
  }
  NR == FNR { cap[$1] = $2; next }
  { ids[++n] = $1; ts[n] = $2 - base }
  END {
    for (i = 1; i <= n; i++) {
      start = ts[i]
      end = (i < n) ? ts[i+1] : (last_ts - base)
      printf "%d\n%s --> %s\n%s\n\n", i, fmt(start), fmt(end), cap[ids[i]]
    }
  }' "$VT_ROOT/demo/chapters.tsv" "$OUT/markers.tsv" > "$OUT/captions.srt"

[ -s "$OUT/captions.srt" ] || die "no captions were built — the session markers are missing"

note "burning the captions"
"$VT_ROOT/scripts/subtitles.sh" -i "$OUT/screen.mp4" -o "$OUT/demo-body.mp4" \
  -s "$OUT/captions.srt" --size 40 --position bottom >/dev/null 2>&1
verify_output "$OUT/demo-body.mp4" video

# animated intro and outro, rendered by the Remotion starter
if [ -s "$VT_ROOT/remotion/out/intro.mp4" ] && [ -s "$VT_ROOT/remotion/out/outro.mp4" ]; then
  note "adding the Remotion intro and outro"
  "$VT_ROOT/scripts/resize.sh" -i "$VT_ROOT/remotion/out/intro.mp4" -o "$OUT/intro-720.mp4" --preset desktop-hd >/dev/null 2>&1
  "$VT_ROOT/scripts/resize.sh" -i "$VT_ROOT/remotion/out/outro.mp4" -o "$OUT/outro-720.mp4" --preset desktop-hd >/dev/null 2>&1
  "$VT_ROOT/scripts/concat.sh" -o "$OUT/video-toolkit-demo.mp4" \
    "$OUT/intro-720.mp4" "$OUT/demo-body.mp4" "$OUT/outro-720.mp4" >/dev/null 2>&1
else
  warn "no Remotion renders found (run npm run render:intro in remotion/); keeping the body only"
  cp "$OUT/demo-body.mp4" "$OUT/video-toolkit-demo.mp4"
fi

verify_output "$OUT/video-toolkit-demo.mp4" video
note "demo ready: $OUT/video-toolkit-demo.mp4 ($(human_size "$(file_size "$OUT/video-toolkit-demo.mp4")"), $(printf '%.0f' "$(duration_of "$OUT/video-toolkit-demo.mp4")")s)"
