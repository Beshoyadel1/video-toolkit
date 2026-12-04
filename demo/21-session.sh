#!/usr/bin/env bash
# session.sh — the script the demo video records. It runs the real tools, for real.
# Recorded by demo/record-demo.sh; every command below is executed, not printed.
set -uo pipefail

ROOT="$VT_ROOT"
cd "$ROOT" || exit 1
export PS1=''
clear

prompt=$'\033[1;32mbeshoy\033[0m:\033[1;34m~/video-toolkit\033[0m$ '

mark() { printf '%s\t%s\n' "$1" "$(date +%s.%N)" >> "$MARKERS"; }

type_run() { # id, command
  local id="$1"; shift
  local cmd="$*"
  mark "$id"
  printf '%s' "$prompt"
  local i
  for ((i = 0; i < ${#cmd}; i++)); do
    printf '%s' "${cmd:i:1}"
    sleep 0.008
  done
  printf '\n'
  sleep 0.5
  eval "$cmd"
  sleep 1.6
}

say() { printf '\033[1;33m%s\033[0m\n' "$*"; sleep 1.2; }

printf '\033[2J\033[H'
say "video-toolkit — كل أداة بتشتغل على ملف حقيقي"
sleep 1

type_run info        "./scripts/info.sh demo/sample/clip-a.mp4"
type_run trim        "./scripts/trim.sh -i demo/sample/clip-a.mp4 -o demo/out/part.mp4 -s 1 -t 2"
type_run concat      "./scripts/concat.sh -o demo/out/joined.mp4 demo/sample/clip-a.mp4 demo/sample/clip-b.mp4"
type_run compress    "./scripts/compress.sh -i demo/sample/clip-a.mp4 -o demo/out/small.mp4 -q 28"
type_run convert     "./scripts/convert.sh -i demo/sample/clip-a.mp4 -o demo/out/clip.webm -q 40"
type_run gif         "./scripts/gif.sh -i demo/sample/clip-a.mp4 -o demo/out/clip.gif -s 1 -t 3 --width 480"
type_run subtitles   "./scripts/subtitles.sh -i demo/sample/clip-a.mp4 -o demo/out/subs.mp4 -s demo/sample/subs.srt --size 44"
type_run audio       "./scripts/audio.sh extract -i demo/sample/clip-a.mp4 -o demo/out/voice.mp3"
type_run mix         "./scripts/audio.sh mix -i demo/sample/clip-a.mp4 --audio demo/out/voice.mp3 -o demo/out/music.mp4 --duck"
type_run speed       "./scripts/speed.sh -i demo/sample/clip-a.mp4 -o demo/out/fast.mp4 --speed 1.5"
type_run resize      "./scripts/resize.sh -i demo/sample/clip-a.mp4 -o demo/out/phone.mp4 --preset phone --mode fill"
type_run watermark   "./scripts/watermark.sh -i demo/sample/clip-a.mp4 -o demo/out/logo.mp4 --logo demo/sample/logo.png --position tr"
type_run thumbnail   "./scripts/thumbnail.sh -i demo/sample/clip-a.mp4 -o demo/out/cover.jpg --time 2 --width 1280"

sleep 1
say "الملفات اللي اتولدت:"
ls -1sh demo/out | sed 's/^/  /'
sleep 3
touch "$DONE"
