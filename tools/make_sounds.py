#!/usr/bin/env python3
"""Synthesize Deadbolt's sound effects from scratch (no samples, no licenses).

Usage (from the repo root, any Python 3, no dependencies):
  python3 tools/make_sounds.py

Writes 44.1 kHz 16-bit mono WAVs into Deadbolt/Resources/Sounds/.
Everything is deterministic (seeded noise), so re-running gives identical files.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44_100
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Deadbolt" / "Resources" / "Sounds"


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix_into(buf, sig, at=0.0, gain=1.0):
    start = int(at * RATE)
    need = start + len(sig)
    if need > len(buf):
        buf.extend([0.0] * (need - len(buf)))
    for i, s in enumerate(sig):
        buf[start + i] += s * gain
    return buf


def partial(freq, seconds, decay, amp=1.0, phase=0.0, bend=0.0):
    """Exponentially decaying sine; `bend` glides pitch down (Hz/s) for weight."""
    n = int(RATE * seconds)
    out = []
    ph = phase
    for i in range(n):
        t = i / RATE
        f = max(20.0, freq - bend * t)
        ph += 2 * math.pi * f / RATE
        out.append(amp * math.sin(ph) * math.exp(-t / decay))
    return out


def noise_burst(seconds, decay, amp, seed, lowpass=0.0, highpass=False):
    rnd = random.Random(seed)
    n = int(RATE * seconds)
    out, lp, prev = [], 0.0, 0.0
    for i in range(n):
        t = i / RATE
        x = rnd.uniform(-1, 1)
        if lowpass:
            lp += lowpass * (x - lp)
            x = lp
        if highpass:
            x, prev = x - prev, x
        out.append(amp * x * math.exp(-t / decay))
    return out


def fade_in(sig, ms=2.0):
    k = max(1, int(RATE * ms / 1000))
    for i in range(min(k, len(sig))):
        sig[i] *= i / k
    return sig


def normalize(buf, peak=0.89):
    m = max(abs(s) for s in buf) or 1.0
    return [s * peak / m for s in buf]


def write(name, buf):
    OUT.mkdir(parents=True, exist_ok=True)
    buf = normalize(buf)
    # 10 ms tail fade so nothing clicks at the end.
    k = int(RATE * 0.01)
    for i in range(k):
        buf[-1 - i] *= i / k
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in buf))
    print(f"wrote {(OUT / name).relative_to(ROOT)}")


def bolt_clunk():
    """The vault door: a deep thud, steel ring, then the bolts seating."""
    buf = silence(0.9)
    thud = fade_in(partial(58, 0.8, 0.16, 1.0, bend=18))
    body = fade_in(partial(97, 0.6, 0.09, 0.55, bend=10))
    knock = noise_burst(0.12, 0.018, 0.9, seed=7, lowpass=0.08)
    ring = [a + b + c for a, b, c in zip(
        partial(412, 0.7, 0.22, 0.10),
        partial(1137, 0.7, 0.14, 0.06),
        partial(2219, 0.7, 0.08, 0.035))]
    mix_into(buf, thud)
    mix_into(buf, body)
    mix_into(buf, knock)
    mix_into(buf, ring)
    # Bolts seating: three short metallic ticks.
    for j, at in enumerate((0.11, 0.15, 0.185)):
        tick = noise_burst(0.03, 0.004, 0.35, seed=20 + j, highpass=True)
        mix_into(buf, tick, at=at)
        mix_into(buf, partial(1780 + 90 * j, 0.06, 0.012, 0.12), at=at)
    return buf


def unbolt():
    """Reverse feel: bolts slide back (ticks first), then a lighter, higher release."""
    buf = silence(0.7)
    for j, at in enumerate((0.0, 0.035, 0.07)):
        mix_into(buf, noise_burst(0.03, 0.004, 0.35, seed=40 + j, highpass=True), at=at)
        mix_into(buf, partial(1650 + 70 * j, 0.05, 0.01, 0.12), at=at)
    mix_into(buf, fade_in(partial(82, 0.5, 0.08, 0.7, bend=-30)), at=0.12)
    mix_into(buf, noise_burst(0.08, 0.012, 0.45, seed=51, lowpass=0.12), at=0.12)
    mix_into(buf, partial(523, 0.5, 0.16, 0.08), at=0.12)
    mix_into(buf, partial(1404, 0.5, 0.09, 0.04), at=0.12)
    return buf


def flap_tick():
    """One split-flap leaf landing: tiny, dry, papery click."""
    buf = silence(0.06)
    mix_into(buf, noise_burst(0.04, 0.003, 0.8, seed=3, highpass=True))
    mix_into(buf, partial(2600, 0.03, 0.004, 0.25))
    mix_into(buf, noise_burst(0.03, 0.002, 0.4, seed=4, highpass=True), at=0.012)
    return buf


if __name__ == "__main__":
    write("bolt-clunk.wav", bolt_clunk())
    write("unbolt.wav", unbolt())
    write("flap-tick.wav", flap_tick())
