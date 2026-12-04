#!/usr/bin/env python3
"""caption.py — turn speech into an .srt with faster-whisper (offline, no API key)."""
import argparse
import os
import sys


def stamp(seconds: float) -> str:
    if seconds < 0:
        seconds = 0
    ms = int(round(seconds * 1000))
    h, ms = divmod(ms, 3600000)
    m, ms = divmod(ms, 60000)
    s, ms = divmod(ms, 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def main() -> int:
    p = argparse.ArgumentParser(description="Speech to SRT with faster-whisper")
    p.add_argument("audio")
    p.add_argument("output")
    p.add_argument("--language", default="", help="ar, en, it … empty = detect")
    p.add_argument("--model", default="small", help="tiny, base, small, medium, large-v3")
    p.add_argument("--translate", action="store_true", help="translate to English")
    a = p.parse_args()

    try:
        from faster_whisper import WhisperModel
    except ImportError:
        print("error: faster-whisper is not installed — run ./setup.sh --with-captions", file=sys.stderr)
        return 2

    cache = os.path.join(os.path.expanduser("~"), ".cache", "video-toolkit", "whisper")
    os.makedirs(cache, exist_ok=True)
    print(f"· loading model '{a.model}' (first run downloads it once)", file=sys.stderr)
    model = WhisperModel(a.model, device="cpu", compute_type="int8", download_root=cache)

    language = a.language or None
    segments, info = model.transcribe(
        a.audio, language=language, vad_filter=True, beam_size=5,
        task="translate" if a.translate else "transcribe",
    )
    print(f"· language: {info.language} ({info.language_probability:.0%})", file=sys.stderr)

    cues = 0
    with open(a.output, "w", encoding="utf-8") as fh:
        for seg in segments:
            text = seg.text.strip()
            if not text:
                continue
            cues += 1
            fh.write(f"{cues}\n{stamp(seg.start)} --> {stamp(seg.end)}\n{text}\n\n")
            print(f"  [{stamp(seg.start)}] {text}", file=sys.stderr)

    print(f"· {cues} cues written to {a.output}", file=sys.stderr)
    return 0 if cues else 3


if __name__ == "__main__":
    sys.exit(main())
