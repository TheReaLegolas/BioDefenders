"""Synthesizes the background music (no downloads, no licenses): python3 tools/gen_music.py
Three seamless loops written to assets/music/: menu (calm), attack (tense), defense (brighter).
Each is a few bars of chords, bass, an arpeggio and light drums; notes that run past the end
wrap around to the start, so the loop has no seam."""
import math
import os
import random
import struct
import wave
from array import array

RATE = 22050
OUT = "assets/music"
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def freq(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octave + 1) - 69) / 12)


def chord_notes(symbol):
    """'Am' -> root name and the three chord tones (semitones from the root)."""
    minor = symbol.endswith("m")
    root = symbol[:-1] if minor else symbol
    return root, [0, 3 if minor else 4, 7]


class Track:
    def __init__(self, bpm, bars, beats_per_bar=4):
        self.beat = 60.0 / bpm
        self.length = int(RATE * self.beat * beats_per_bar * bars)
        self.buf = array("f", [0.0]) * self.length
        self.bar = self.beat * beats_per_bar

    def add(self, start_s, samples, gain):
        i0 = int(start_s * RATE)
        n = self.length
        buf = self.buf
        for k, v in enumerate(samples):
            buf[(i0 + k) % n] += v * gain

    def write(self, name, peak=0.55):
        top = max(abs(v) for v in self.buf) or 1.0
        os.makedirs(OUT, exist_ok=True)
        with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(32767 * peak * v / top)) for v in self.buf))
        print(f"{name}: {self.length / RATE:.1f} s")


# --- Instruments ------------------------------------------------------------------

def pad(f, seconds):
    """Soft detuned triangle chord voice with slow attack and release."""
    n = int(seconds * RATE)
    out = []
    phases = [0.0, 0.0, 0.0]
    detune = [1.0, 1.004, 0.996]
    lp = 0.0
    for i in range(n):
        t = i / RATE
        v = 0.0
        for j in range(3):
            phases[j] = (phases[j] + f * detune[j] / RATE) % 1.0
            p = phases[j]
            v += 4 * abs(p - 0.5) - 1  # triangle
        lp += (v - lp) * 0.08  # gentle low-pass
        env = min(1.0, t / 0.6) * min(1.0, (seconds - t) / 0.8)
        out.append(lp * env / 3)
    return out


def pluck(f, seconds=0.6):
    """Karplus-Strong plucked string: bright attack, natural decay."""
    period = max(2, int(RATE / f))
    ring = [random.uniform(-1, 1) for _ in range(period)]
    out = []
    for i in range(int(seconds * RATE)):
        v = ring[i % period]
        nxt = ring[(i + 1) % period]
        ring[i % period] = 0.497 * (v + nxt)
        out.append(v)
    return out


def bass(f, seconds):
    n = int(seconds * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        v = math.sin(2 * math.pi * f * t) + 0.3 * math.sin(4 * math.pi * f * t)
        env = min(1.0, t / 0.01) * math.exp(-t * 2.5) * min(1.0, (seconds - t) / 0.03)
        out.append(v * env)
    return out


def kick():
    out = []
    for i in range(int(0.25 * RATE)):
        t = i / RATE
        f = 50 + 90 * math.exp(-t * 30)
        out.append(math.sin(2 * math.pi * f * t) * math.exp(-t * 14))
    return out


def hat(seconds=0.05):
    out, last = [], 0.0
    for i in range(int(seconds * RATE)):
        noise = random.uniform(-1, 1)
        hp = noise - last  # crude high-pass
        last = noise
        out.append(hp * math.exp(-i / RATE * 70))
    return out


def snare():
    out = []
    for i in range(int(0.18 * RATE)):
        t = i / RATE
        out.append((random.uniform(-1, 1) * 0.8 + 0.4 * math.sin(2 * math.pi * 190 * t)) * math.exp(-t * 22))
    return out


# --- Songs ------------------------------------------------------------------------

def song(name, bpm, progression, bars_per_chord, octave, arp_pattern, drums, peak, pad_gain=0.35, seed=1):
    random.seed(seed)
    bars = len(progression) * bars_per_chord
    tr = Track(bpm, bars)
    k, h, s = kick(), hat(), snare()
    for ci, symbol in enumerate(progression):
        root, tones = chord_notes(symbol)
        start = ci * bars_per_chord * tr.bar
        length = bars_per_chord * tr.bar
        base = freq(root, octave)
        for semis in tones:
            tr.add(start, pad(base * 2 ** (semis / 12), length + 0.6), pad_gain)
        # Bass on the root.
        steps = bars_per_chord * 4 if drums else bars_per_chord
        step_len = length / steps
        for b in range(steps):
            tr.add(start + b * step_len, bass(base / 2, step_len * 0.95), 0.45 if drums else 0.3)
        # Arpeggio in 8th notes over the chord tones (+ octave).
        notes = [base * 2 ** (x / 12) for x in tones] + [base * 2]
        eighth = tr.beat / 2
        for b in range(int(length / eighth)):
            idx = arp_pattern[b % len(arp_pattern)]
            if idx is None:
                continue
            tr.add(start + b * eighth, pluck(notes[idx] * 2, 0.5), 0.32)
        if drums:
            for bar in range(bars_per_chord):
                t0 = start + bar * tr.bar
                tr.add(t0, k, 0.8)
                tr.add(t0 + 2 * tr.beat, k, 0.8)
                if ci > 0 or bar > 0:
                    tr.add(t0 + tr.beat, s, 0.35)
                    tr.add(t0 + 3 * tr.beat, s, 0.35)
                for e in range(8):
                    tr.add(t0 + e * eighth + eighth * 0.5 * (e % 2), h, 0.18 if e % 2 else 0.1)
    tr.write(name, peak)


song("menu", 76, ["Am", "F", "C", "G"], 2, 3, [0, None, 1, None, 2, None, 1, None], False, 0.5, pad_gain=0.45, seed=2)
song("attack", 112, ["Em", "C", "D", "Bm", "Em", "C", "Am", "B"], 2, 3, [0, 1, 2, 3, 2, 1, 0, 2], True, 0.5, seed=3)
song("defense", 100, ["C", "G", "Am", "F", "C", "G", "F", "G"], 2, 3, [0, 2, 1, 3, 0, 2, 3, 2], True, 0.5, seed=4)
