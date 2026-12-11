#!/usr/bin/env python3
"""Synthesizes the app's cheerful reminder sounds (stdlib only).

Usage: python3 tools/make-sounds.py <out-dir>
Writes uchqun-qongiroq.wav, uchqun-marimba.wav, uchqun-sakrash.wav (16-bit, 44.1 kHz, mono).
macOS notification sounds must be under 30 s; these are about 2-3 s.
"""
import math, os, struct, sys, wave

RATE = 44100

def note(freq, start, dur, partials, decay, amp=1.0):
    """One struck note: a sum of sine partials (ratio, gain) with an exponential decay."""
    out = []
    n = int(dur * RATE)
    for i in range(n):
        t = i / RATE
        attack = min(1.0, t / 0.004)              # 4 ms soft attack, no click
        env = attack * math.exp(-t * decay)
        s = sum(g * math.sin(2 * math.pi * freq * r * t) for r, g in partials)
        out.append(amp * env * s)
    return start, out

def mix(notes, total):
    buf = [0.0] * int(total * RATE)
    for start, samples in notes:
        o = int(start * RATE)
        for i, s in enumerate(samples):
            if o + i < len(buf):
                buf[o + i] += s
    peak = max(abs(x) for x in buf) or 1.0
    # fade the last 60 ms so the file never ends on a click
    fade = int(0.06 * RATE)
    for i in range(fade):
        buf[-1 - i] *= i / fade
    return [x / peak * 0.85 for x in buf]

def write(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(x * 32767)) for x in samples))

F = lambda name: 440 * 2 ** ((name - 69) / 12)   # MIDI note -> Hz
BELL = [(1, 1.0), (2.0, 0.45), (3.0, 0.2), (4.2, 0.12)]
MARIMBA = [(1, 1.0), (4.0, 0.25), (10.0, 0.05)]
SPARK = [(1, 1.0), (2.0, 0.3), (3.0, 0.1)]

def qongiroq():   # bright bell arpeggio C-E-G-C, played twice
    seq = [84, 88, 91, 96]
    ns = []
    for rep in (0, 1.1):
        for k, m in enumerate(seq):
            ns.append(note(F(m), rep + k * 0.12, 1.2, BELL, 4.0, 0.9))
    return mix(ns, 2.6)

def marimba():    # warm wooden melody G-C-E-G … E-G
    seq = [(79, 0), (84, .15), (88, .30), (91, .45), (88, .75), (91, .90)]
    return mix([note(F(m), t, 0.9, MARIMBA, 6.5) for m, t in seq], 2.0)

def sakrash():    # playful "ding-ding!" hop up a fifth, with a sparkle on top
    ns = [note(F(83), 0.00, 0.6, SPARK, 7), note(F(90), 0.14, 0.8, SPARK, 6),
          note(F(83), 0.70, 0.6, SPARK, 7), note(F(90), 0.84, 0.8, SPARK, 6),
          note(F(102), 1.02, 0.9, BELL, 5, 0.5)]
    return mix(ns, 2.1)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for name, fn in [("uchqun-qongiroq", qongiroq), ("uchqun-marimba", marimba), ("uchqun-sakrash", sakrash)]:
        write(os.path.join(out, name + ".wav"), fn())
        print("wrote", name + ".wav")
