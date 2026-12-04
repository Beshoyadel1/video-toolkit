#!/usr/bin/env bash
# info.sh — what is inside a media file: size, length, codecs, bitrate.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
info.sh — معلومات عن أي ملف فيديو أو صوت / what is inside a media file

  ./scripts/info.sh file.mp4
  ./scripts/info.sh *.mp4

  -h, --help   this text

Prints duration, resolution, frame rate, codecs and bitrate for each file.
مثال: اعرف مقاس ومدة الفيديو قبل ما تشتغل عليه
  ./scripts/info.sh clip.mp4
USAGE
}

[ $# -ge 1 ] || { usage; exit 1; }
case "$1" in -h|--help) usage; exit 0 ;; esac
need_media_tools
for f in "$@"; do
  require_file "$f"
  echo "── $f"
  echo "   size        $(human_size "$(file_size "$f")")"
  echo "   duration    $(printf '%.2f' "$(duration_of "$f")")s"
  vs="$(video_size "$f")"
  [ -z "$vs" ] || echo "   resolution  ${vs}"
  fps="$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of default=nw=1:nk=1 "$f" 2>/dev/null || true)"
  [ -z "$fps" ] || echo "   frame rate  $(awk -v r="$fps" 'BEGIN{split(r,a,"/"); if(a[2]) printf "%.2f fps", a[1]/a[2]; else print r" fps"}')"
  echo "   video codec $(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$f" 2>/dev/null || echo none)"
  echo "   audio codec $(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$f" 2>/dev/null || echo none)"
  echo "   bitrate     $(ffprobe -v error -show_entries format=bit_rate -of default=nw=1:nk=1 "$f" 2>/dev/null | awk '{ if ($1>0) printf "%.0f kbps", $1/1000; else print "unknown" }')"
done
