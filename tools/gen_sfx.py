"""Synthesizes the game's sound effects (no downloads, no licenses): python3 tools/gen_sfx.py
Writes 16-bit mono WAVs to assets/sfx/. Each sound is a few lines of tone/noise math."""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = "assets/sfx"
random.seed(3)


def write(name, samples):
    os.makedirs(OUT, exist_ok=True)
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(32767 * 0.8 * s / peak)) for s in samples))


def tone(freq_from, freq_to, seconds, attack=0.005, decay=None, wave_shape="sine"):
    n = int(RATE * seconds)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        f = freq_from + (freq_to - freq_from) * t
        phase += 2 * math.pi * f / RATE
        v = math.sin(phase) if wave_shape == "sine" else (1.0 if math.sin(phase) > 0 else -1.0) * 0.4
        env = min(1.0, i / max(1, RATE * attack))
        env *= (1 - t) ** (decay if decay else 1.5)
        out.append(v * env)
    return out


def noise(seconds, smooth=0.0, decay=2.0):
    n = int(RATE * seconds)
    out, last = [], 0.0
    for i in range(n):
        t = i / n
        last = last * smooth + random.uniform(-1, 1) * (1 - smooth)
        out.append(last * min(1.0, i / (RATE * 0.01)) * (1 - t) ** decay)
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] for p in parts if i < len(p)) for i in range(n)]


def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(RATE * gap)
    return out


write("throw", noise(0.16, smooth=0.6, decay=1.2))
write("whistle", tone(700, 1300, 0.25, decay=0.6))
write("infect", tone(420, 160, 0.12, decay=2.0))
write("hit", tone(220, 120, 0.05, decay=1.0, wave_shape="square"))
write("die", tone(500, 90, 0.14, decay=1.5))
write("card", mix(tone(1320, 1320, 0.18, decay=3.0), tone(1980, 1980, 0.12, decay=4.0)))
write("capture", seq(tone(523, 523, 0.12), tone(659, 659, 0.12), tone(784, 784, 0.3, decay=2.0)))
write("lost", seq(tone(523, 523, 0.14), tone(415, 415, 0.14), tone(330, 330, 0.3, decay=2.0)))
write("cough", mix(noise(0.35, smooth=0.3, decay=2.5), tone(160, 90, 0.3, decay=2.0)))
write("fever", tone(220, 330, 0.6, attack=0.1, decay=0.8))
write("antibiotic", seq(tone(880, 880, 0.08), tone(660, 660, 0.08), tone(440, 440, 0.2, decay=2.0)))
write("win", seq(tone(523, 523, 0.12), tone(659, 659, 0.12), tone(784, 784, 0.12), tone(1046, 1046, 0.5, decay=1.5)))
write("loss", seq(tone(392, 392, 0.18), tone(330, 330, 0.18), tone(262, 262, 0.6, decay=1.5)))
write("burst", mix(noise(0.2, smooth=0.2, decay=3.0), tone(300, 600, 0.15, decay=2.0)))
write("wash", noise(1.2, smooth=0.92, decay=0.7))
print("wrote", len(os.listdir(OUT)), "sounds to", OUT)
