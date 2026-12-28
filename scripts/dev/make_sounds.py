"""The game's signals, made from arithmetic: a click, an answer, a petition, a family come and a family gone.

    python scripts/dev/make_sounds.py [assets/audio]

Music, countryside and natural sounds come from record_sounds.py. Same script, same bytes.
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 24000
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    semitone = NOTES[name[0]] + (1 if "#" in name else 0) + 12 * (int(name[-1]) + 1)
    return 440.0 * 2.0 ** ((semitone - 69) / 12.0)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def add(into, sound, at, loud=1.0):
    start = int(max(at, 0.0) * RATE)
    end = min(len(into), start + len(sound))
    if end > start:
        into[start:end] += sound[: end - start] * loud


def pluck(hz, seconds=2.6, bright=1.0, place=0.18):
    """A gut string: partials that fade the faster the higher they are."""
    t = times(seconds)
    out = np.zeros_like(t)
    for k in range(1, 28):
        f = hz * k * np.sqrt(1.0 + 0.00006 * k * k)
        if f > RATE * 0.45:
            break
        weight = np.sin(np.pi * k * place) / k ** (1.35 - 0.25 * bright)
        out += weight * np.sin(2 * np.pi * f * t) * np.exp(-t * (0.9 + hz / 420.0 + 0.055 * k * k))
    out *= np.minimum(t / 0.0025, 1.0)
    return out * np.minimum((seconds - t) / 0.05, 1.0)


def band(rng, count, low, high, slope=0.0):
    """Noise between two pitches; slope tilts it toward the low end."""
    f = np.fft.rfftfreq(count, 1.0 / RATE)
    shape = 1 / (1 + (low / np.maximum(f, 1e-3)) ** 4) / (1 + (f / high) ** 4) * np.maximum(f, 20.0) ** -slope
    out = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), count)
    return out / np.sqrt(np.mean(out ** 2))


def room(sound, rng, seconds=1.4, wet=0.22):
    """A small stone room."""
    t = times(seconds)
    tail = rng.normal(size=len(t)) * np.exp(-t * 5.2)
    size = len(sound) + len(t)
    wide = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(tail, size), size)
    wide *= np.sqrt(np.mean(sound ** 2) / max(np.mean(wide ** 2), 1e-12))
    out = np.concatenate([sound, np.zeros(len(t))])
    return out + wide * wet


def knock(rng, hz=420.0, seconds=0.16, hard=1.0):
    t = times(seconds)
    body = sum(np.sin(2 * np.pi * hz * r * t) * np.exp(-t * d) * a for r, d, a in ((1, 38, 1), (2.3, 60, 0.5), (3.9, 90, 0.3)))
    return body + band(rng, len(t), 900, 5000) * np.exp(-t * 180) * 0.35 * hard


def bell(hz, seconds=2.6):
    t = times(seconds)
    parts = ((0.5, 1.1, 0.35), (1, 1.6, 1), (1.19, 2.2, 0.5), (1.5, 2.8, 0.3), (2, 3.2, 0.45), (2.74, 5, 0.2), (3.76, 7, 0.12))
    return sum(np.sin(2 * np.pi * hz * r * t) * np.exp(-t * d) * a for r, d, a in parts) * np.minimum(t / 0.002, 1)


def soften(sound, attack, top):
    """A slower start and no glare: nothing sharp in the first `attack` seconds, little above `top` Hz."""
    f = np.fft.rfftfreq(len(sound), 1.0 / RATE)
    out = np.fft.irfft(np.fft.rfft(sound) / (1 + (f / top) ** 4), len(sound))
    t = times(len(sound) / RATE)[: len(out)]
    return out * np.sin(np.minimum(t / attack, 1.0) * np.pi / 2) ** 2


def effects():
    rng = np.random.default_rng(21)
    out = {}
    # Heard hundreds of times an evening, so low, soft and short: the owner found the first ones a high, clunky "dink"
    # (2026-12-28), an instant attack at 440 to 1760 Hz.
    out["click"] = soften(knock(rng, 340, 0.09, 0.15), 0.004, 1800)
    answer = np.zeros(int(0.9 * RATE))
    add(answer, knock(rng, 210, 0.14, 0.2), 0, 0.6)
    add(answer, pluck(pitch("D3"), 0.85, 0.1, 0.4), 0.02, 0.5)
    add(answer, pluck(pitch("A3"), 0.8, 0.1, 0.4), 0.08, 0.3)
    out["answer"] = soften(room(answer, rng, 0.6, 0.18), 0.012, 1600)
    petition = np.zeros(int(2.6 * RATE))
    add(petition, bell(pitch("D4"), 2.2), 0, 0.6)
    add(petition, bell(pitch("A4"), 2.0), 0.34, 0.35)
    out["petition"] = soften(room(petition, rng, 1.0, 0.3), 0.02, 2200)
    family = np.zeros(int(2.4 * RATE))
    for i, name in enumerate(("D4", "F4", "A4", "D5")):
        add(family, pluck(pitch(name), 1.8), 0.11 * i, 0.55)
    out["family"] = room(family, rng)
    loss = np.zeros(int(3.0 * RATE))
    for i, name in enumerate(("A3", "F3", "D3")):
        add(loss, pluck(pitch(name), 2.2, 0.3), 0.42 * i, 0.7)
    out["loss"] = room(loss, rng, 1.8, 0.35)
    return out


# How loud each stands: the oftener it is heard, the quieter.
PEAKS = {"click": 0.22, "answer": 0.34, "petition": 0.42, "family": 0.5, "loss": 0.55}


def save(folder, name, sound, peak):
    sound = sound - np.mean(sound)
    sound = np.tanh(sound / np.max(np.abs(sound)) * 1.15) / np.tanh(1.15) * peak
    with wave.open(str(folder / (name + ".wav")), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((sound * 32767).astype("<i2").tobytes())
    rms = 20 * np.log10(np.sqrt(np.mean(sound ** 2)) + 1e-9)
    print("%-16s %5.1f s  peak %.2f  loudness %6.1f dB" % (name, len(sound) / RATE, np.max(np.abs(sound)), rms))


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    folder.mkdir(parents=True, exist_ok=True)
    for name, sound in effects().items():
        save(folder, "fx_" + name, sound, PEAKS[name])


if __name__ == "__main__":
    main()
