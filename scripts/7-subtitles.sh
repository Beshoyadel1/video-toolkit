#!/usr/bin/env bash
# subtitles.sh — burn subtitles, or one line of Arabic/English text, into the picture.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() {
cat <<'USAGE'
subtitles.sh — حرق الترجمة أو كتابة نص على الفيديو / burn subtitles or a text line

  ./scripts/subtitles.sh -i in.mp4 -o out.mp4 -s subs.srt
  ./scripts/subtitles.sh -i in.mp4 -o out.mp4 -s subs.srt --size 46 --position top
  ./scripts/subtitles.sh -i in.mp4 -o out.mp4 --text "عيد ميلاد سعيد" --position center --size 72
  ./scripts/subtitles.sh -i in.mp4 -o out.mp4 --text "سطر تحت" --duration 5

  -i, --input        source video (required)
  -o, --output       output file (required)
  -s, --subs         subtitle file: .srt, .ass or .vtt
      --text         one line of text to burn instead of a subtitle file
      --position     bottom | center | top            (default bottom)
      --size         font size in pixels              (default 42)
      --font         font family                      (default "Noto Naskh Arabic")
      --color        text colour, #RRGGBB or white    (default white)
      --outline      outline colour                   (default black)
      --margin       distance from the edge in pixels (default 6% of the height)
      --duration     only burn during the first N seconds
      --fonts-dir    folder holding your own .ttf/.otf files
  -h, --help         this text

Arabic, Hebrew and Persian are shaped and right-to-left ordered correctly:
the text is rendered by libass, the same engine a video player uses, not by a
plain overlay.

مثال: ترجمة عربية محروقة في الفيديو
  ./scripts/subtitles.sh -i lesson.mp4 -o lesson-sub.mp4 -s lesson-ar.srt --size 46
USAGE
}

input="" output="" subs="" text="" position=bottom size=42
font="$VT_FONT_DEFAULT" color="#FFFFFF" outline="#000000" margin="" dur="" fontsdir=""
while [ $# -gt 0 ]; do
  case "$1" in
    -i|--input)     input="${2:-}"; shift 2 ;;
    -o|--output)    output="${2:-}"; shift 2 ;;
    -s|--subs)      subs="${2:-}"; shift 2 ;;
    --text)         text="${2:-}"; shift 2 ;;
    --position)     position="${2:-}"; shift 2 ;;
    --size)         size="${2:-}"; shift 2 ;;
    --font)         font="${2:-}"; shift 2 ;;
    --color)        color="${2:-}"; shift 2 ;;
    --outline)      outline="${2:-}"; shift 2 ;;
    --margin)       margin="${2:-}"; shift 2 ;;
    --duration)     dur="${2:-}"; shift 2 ;;
    --fonts-dir)    fontsdir="${2:-}"; shift 2 ;;
    -h|--help)      usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

need_media_tools
require_file "$input"
[ -n "$output" ] || die "no output file given (-o)"
[ -n "$subs" ] || [ -n "$text" ] || die "give --subs FILE or --text \"...\""
[ -z "$subs" ] || [ -z "$text" ] || die "use either --subs or --text, not both"
[ -z "$subs" ] || require_file "$subs"
is_number "$size" || die "--size must be a number"
case "$position" in bottom) align=2 ;; center) align=5 ;; top) align=8 ;; *) die "--position must be bottom, center or top" ;; esac

size_px="$(video_size "$input")"
[ -n "$size_px" ] || die "cannot read the video size of $input"
vw="${size_px%x*}"; vh="${size_px#*x}"
[ -n "$margin" ] || margin="$(awk -v h="$vh" 'BEGIN{ m=int(h*0.06); if (m<20) m=20; print m }')"
is_number "$margin" || die "--margin must be a number"

# #RRGGBB -> &H00BBGGRR (the colour order ASS uses)
to_ass_colour() {
  local c="$1"
  case "$c" in
    white|"#FFFFFF"|"#ffffff") printf '&H00FFFFFF'; return ;;
    black|"#000000"|"#000000") printf '&H00000000'; return ;;
    yellow|"#FFFF00"|"#ffff00") printf '&H0000FFFF'; return ;;
  esac
  [[ "$c" =~ ^#([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})$ ]] || die "bad colour: $c (use #RRGGBB)"
  printf '&H00%s%s%s' "${BASH_REMATCH[3]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[1]}"
}
primary="$(to_ass_colour "$color")"
outline_c="$(to_ass_colour "$outline")"

style="Style: Default,${font},${size},${primary},&H000000FF,${outline_c},&H80000000,0,0,0,0,100,100,0,0,1,3,0,${align},${margin},${margin},${margin},1"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/vt-subs.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
ass="$tmp/burn.ass"

if [ -n "$text" ]; then
  safe_text="${text//$'\n'/\\N}"
  cat > "$ass" <<ASS
[Script Info]
ScriptType: v4.00+
PlayResX: ${vw}
PlayResY: ${vh}
WrapStyle: 0
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
${style}

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,9:59:59.00,Default,,0,0,0,,{\an${align}}${safe_text}
ASS
else
  # any subtitle file -> ASS, then take it over: our resolution, our style, our position
  ffmpeg -hide_banner -loglevel error -y -i "$subs" "$tmp/base.ass" \
    || die "could not read the subtitle file: $subs"
  [ -s "$tmp/base.ass" ] || die "the subtitle file produced no cues: $subs"
  awk -v style="$style" -v vw="$vw" -v vh="$vh" -v an="$align" '
    BEGIN { FS="," ; OFS="," ; styled=0 }
    /^PlayResX:/ { print "PlayResX: " vw ; next }
    /^PlayResY:/ { print "PlayResY: " vh ; next }
    /^Style:/ {
      if (!styled) { print style ; styled=1 }
      next
    }
    /^Dialogue:/ {
      head=$1
      for (i=2; i<=9; i++) head = head "," $i
      body = substr($0, length(head)+2)
      if (body !~ /^\{/) body = "{\\an" an "}" body
      print head "," body
      next
    }
    { print }
  ' "$tmp/base.ass" > "$ass"
  [ -s "$ass" ] || die "could not build the styled subtitle file"
fi

vf="subtitles=$(filter_path "$ass")"
if [ -n "$fontsdir" ]; then
  [ -d "$fontsdir" ] || die "--fonts-dir not found: $fontsdir"
  vf="subtitles=$(filter_path "$ass"):fontsdir=$(filter_path "$fontsdir")"
fi

mkdir -p "$(dirname "$output")"
if [ -n "$dur" ]; then
  ffmpeg_run -i "$input" -t "$(to_seconds "$dur")" -vf "$vf" \
    -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a copy "$output"
else
  ffmpeg_run -i "$input" -vf "$vf" \
    -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a copy "$output"
fi
verify_output "$output" video
note "burned $( [ -n "$text" ] && echo "one text line" || echo "$(basename "$subs")" ) with ${font} at ${size}px, ${position}"
