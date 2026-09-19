"""Generate Inkbound's original compact synthesized score and effects (stdlib only)."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(42)


def write(name, samples):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 27000)) for v in samples))


def note(freq, duration, volume=0.5):
    return [volume * math.sin(2 * math.pi * freq * i / RATE) * math.exp(-i / RATE * 6) * min(1, i / (RATE * 0.008)) for i in range(int(RATE * duration))]


for name, frequencies in {
    "click": [660], "summon": [294, 440], "shoot": [130, 75],
    "skill": [392, 523, 784], "upgrade": [330, 440, 660],
    "victory": [262, 330, 392, 523, 660], "defeat": [330, 294, 220],
    "hero": [196, 294, 392], "wave": [146, 196],
}.items():
    samples = []
    for frequency in frequencies:
        samples.extend(note(frequency, 0.07 if name == "click" else 0.12))
    write(name, samples)

# 32-second acoustic-like modal loop: soft plucks, pads, and a muted pulse.
duration = 32
score = [0.0] * (RATE * duration)
chords = [[146.83, 174.61, 220], [130.81, 164.81, 196], [116.54, 146.83, 174.61], [130.81, 164.81, 196]]
melody = [0, 2, 1, 2, 0, 1, 2, 1]
for beat in range(64):
    chord = chords[(beat // 16) % 4]
    freq = chord[melody[beat % 8]] * (2 if beat % 4 else 1)
    start = int(beat * 0.5 * RATE)
    tone = note(freq, 1.2, 0.28)
    for i, value in enumerate(tone):
        score[(start + i) % len(score)] += value
    if beat % 2 == 0:
        for i in range(int(RATE * 0.15)):
            t = i / RATE
            score[(start + i) % len(score)] += 0.08 * math.sin(2 * math.pi * (65 - t * 140) * t) * math.exp(-t * 26)
for i in range(len(score)):
    t = i / RATE
    chord = chords[min(3, int(t / 8))]
    envelope = math.sin(math.pi * (t % 8) / 8) ** 2
    score[i] += envelope * sum(math.sin(2 * math.pi * f * 0.5 * t) for f in chord) * 0.045
write("theme", score)
print("Generated 10 original audio files.")
