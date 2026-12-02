#!/usr/bin/env python3
"""TTS Kokoro: text -> voice.wav (lokal, tanpa API key).
Usage: python3 tts_kokoro.py <script.txt> <out.wav> [--voice af_sarah] [--speed 1.0]
"""
import argparse, sys, re


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("script")
    ap.add_argument("out")
    ap.add_argument("--voice", default="am_michael")
    ap.add_argument("--speed", type=float, default=1.0)
    a = ap.parse_args()

    try:
        from kokoro import KPipeline
        import numpy as np
        import soundfile as sf
    except ImportError as e:
        print("ERR: butuh kokoro + numpy + soundfile. Install: pip install kokoro misaki[en] numpy soundfile", file=sys.stderr)
        sys.exit(1)

    text = open(a.script, encoding="utf-8").read()
    # pecah jadi kalimat
    sentences = [s.strip() for s in re.split(r"(?<=[.!?])\s+", text) if s.strip()]

    pipeline = KPipeline(lang_code="a")  # 'a' = American English
    chunks = []
    for sent in sentences:
        for result in pipeline(sent, voice=a.voice, speed=a.speed):
            chunks.append(result.audio)

    audio = np.concatenate(chunks) if chunks else np.zeros(1, dtype=np.float32)
    sf.write(a.out, audio, 24000)
    print("WROTE", a.out, "dur=%.2fs" % (len(audio) / 24000))


if __name__ == "__main__":
    main()
