"""Every sound in the game, made from arithmetic: no recordings, so no licences to clear.

    python scripts/dev/make_sounds.py [assets/audio]

Loops are built from whole-length spectra, so their ends meet without a seam. The tunes are written out below, one a
season: a lute, a second lute under it, and a recorder on the repeats. Same script, same bytes.
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 24000
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {
    "Dm": "D3 A3 D4 F4", "F": "F2 C3 A3 F4", "G": "G2 D3 B3 G4", "Am": "A2 E3 C4 E4", "C": "C3 G3 C4 E4",
    "Em": "E2 B2 G3 E4", "D": "D3 A3 D4 F#4",
}
# (beats to a bar, beats a minute, chords by bar, tune) for each part; tunes are "note beats".
TUNES = {
    "spring": dict(beats=3, tempo=88, seed=3, recorder=0.5, drone=None, parts={
        "A": ("Dm Dm G Dm F C Am Dm",
              "D5 1.5 C5 .5 B4 1 A4 2 F4 1 G4 1.5 A4 .5 B4 1 A4 2 D4 1 F4 1.5 G4 .5 A4 1 G4 1.5 F4 .5 E4 1 F4 1 E4 1 C4 1 D4 3"),
        "B": ("F C Am Am F G C Dm",
              "A4 1 C5 1 D5 1 E5 2 D5 1 C5 1.5 B4 .5 C5 1 A4 3 F4 1 A4 1 C5 1 B4 1.5 A4 .5 G4 1 A4 1 G4 .5 F4 .5 E4 1 D4 3"),
    }),
    "summer": dict(beats=3, tempo=112, seed=5, recorder=0.55, drone="G2", parts={
        "A": ("G F G C G F F G",
              "G4 .5 A4 .5 B4 .5 D5 .5 B4 .5 G4 .5 A4 .5 B4 .5 A4 .5 F4 .5 D4 .5 F4 .5 G4 .5 A4 .5 B4 .5 D5 .5 E5 .5 D5 .5 "
              "C5 .5 B4 .5 C5 .5 E5 1.5 D5 .5 E5 .5 D5 .5 B4 .5 A4 .5 G4 .5 A4 .5 B4 .5 A4 .5 F4 .5 D4 .5 F4 .5 "
              "A4 .5 G4 .5 F4 .5 A4 .5 G4 .5 F4 .5 G4 3"),
        "B": ("G C G F G C F G",
              "D5 .5 E5 .5 D5 .5 B4 .5 C5 .5 D5 .5 E5 .5 F5 .5 E5 .5 C5 1.5 D5 .5 C5 .5 B4 .5 A4 .5 G4 .5 B4 .5 A4 1.5 F4 1.5 "
              "D5 .5 E5 .5 D5 .5 B4 .5 C5 .5 D5 .5 E5 .5 F5 .5 E5 .5 C5 1.5 D5 .5 C5 .5 A4 .5 F4 .5 G4 .5 A4 .5 G4 3"),
    }),
    "autumn": dict(beats=4, tempo=84, seed=7, recorder=0.4, drone=None, parts={
        "A": ("Am F G Am C G Em Am",
              "E4 1 A4 2 B4 1 C5 1.5 B4 .5 A4 2 G4 1 B4 1 D5 1 B4 1 A4 4 C5 1 D5 1 E5 2 D5 1 C5 1 B4 1 G4 1 A4 1 G4 1 E4 1 G4 1 A4 4"),
        "B": ("C G F C F Em G Am",
              "E5 2 D5 1 C5 1 D5 2 B4 2 C5 2 B4 1 A4 1 G4 4 A4 1 B4 1 C5 1 A4 1 B4 1.5 A4 .5 G4 1 E4 1 A4 1 B4 .5 C5 .5 B4 1 G4 1 A4 4"),
    }),
    "winter": dict(beats=3, tempo=58, seed=11, recorder=0.0, drone="E2", parts={
        "A": ("Em G Em Em C G D Em", "E4 3 G4 2 F#4 1 E4 3 B3 3 C4 2 D4 1 E4 2 G4 1 F#4 2 D4 1 E4 3"),
        "B": ("Em C D Em G D C Em", "B4 3 A4 2 G4 1 F#4 2 G4 1 E4 3 G4 1 A4 1 B4 1 A4 2 F#4 1 G4 1 F#4 1 D4 1 E4 3"),
    }),
}


def pitch(name):
    semitone = NOTES[name[0]] + (1 if "#" in name else 0) + 12 * (int(name[-1]) + 1)
    return 440.0 * 2.0 ** ((semitone - 69) / 12.0)


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def add(into, sound, at, loud=1.0, wrap=False):
    start = int((at if wrap else max(at, 0.0)) * RATE)
    if wrap:
        np.add.at(into, (start + np.arange(len(sound))) % len(into), sound * loud)
        return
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


def blow(hz, seconds, rng):
    """A recorder: nearly a pure tone, a little breath, a slow shake that comes in late."""
    t = times(seconds + 0.12)
    shake = 0.004 * np.sin(2 * np.pi * 4.8 * t) * np.clip((t - 0.25) / 0.5, 0, 1)
    phase = 2 * np.pi * np.cumsum(hz * (1 + shake)) / RATE
    tone = np.sin(phase) + 0.16 * np.sin(2 * phase) + 0.09 * np.sin(3 * phase)
    breath = band(rng, len(t), hz * 0.9, hz * 3.5) * 0.05
    swell = np.minimum(t / 0.07, 1.0) * np.clip((seconds + 0.12 - t) / 0.12, 0, 1)
    return (tone + breath) * swell * 0.5


def band(rng, count, low, high, slope=0.0):
    """Noise between two pitches that joins its own beginning; slope tilts it toward the low end."""
    f = np.fft.rfftfreq(count, 1.0 / RATE)
    shape = 1 / (1 + (low / np.maximum(f, 1e-3)) ** 4) / (1 + (f / high) ** 4) * np.maximum(f, 20.0) ** -slope
    out = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), count)
    return out / np.sqrt(np.mean(out ** 2))


def drift(rng, count, waves, low, high):
    """A slow wander between two levels that also joins its beginning."""
    t = np.arange(count) / count
    out = sum(np.sin(2 * np.pi * (k * t + rng.random())) / np.sqrt(k) for k in range(1, waves + 1))
    out = (out - out.min()) / (out.max() - out.min())
    return low + (high - low) * out


def room(sound, rng, seconds=1.4, wet=0.22):
    """A small stone room."""
    t = times(seconds)
    tail = rng.normal(size=len(t)) * np.exp(-t * 5.2)
    size = len(sound) + len(t)
    wide = np.fft.irfft(np.fft.rfft(sound, size) * np.fft.rfft(tail, size), size)
    wide *= np.sqrt(np.mean(sound ** 2) / max(np.mean(wide ** 2), 1e-12))
    out = np.concatenate([sound, np.zeros(len(t))])
    return out + wide * wet


def play_tune(song):
    rng = np.random.default_rng(song["seed"])
    beat = 60.0 / song["tempo"]
    order = ["A", "A", "B", "A"]
    bars = sum(len(song["parts"][p][0].split()) for p in order)
    length = bars * song["beats"] * beat + 4.0
    out = np.zeros(int(length * RATE))
    at = 0.0
    for turn, part in enumerate(order):
        chords, tune = song["parts"][part]
        for bar, chord in enumerate(chords.split()):
            start = at + bar * song["beats"] * beat
            strings = CHORDS[chord].split()
            add(out, pluck(pitch(strings[0]), 3.2, 0.5), start + rng.normal(0, 0.006), 0.42)
            for step in range(1, song["beats"]):
                soft = 0.17 if turn == 0 else 0.22
                add(out, pluck(pitch(strings[1 + (step - 1) % 3]), 2.4, 0.4), start + step * beat + rng.normal(0, 0.009), soft)
        words = tune.split()
        when = at
        for name, beats in zip(words[::2], words[1::2]):
            beats = float(beats)
            on = when + rng.normal(0, 0.008)
            strong = 1.0 if abs((when - at) / beat % song["beats"]) < 0.01 else 0.82
            add(out, pluck(pitch(name), 2.8, 1.0), max(on, 0.0), 0.62 * strong)
            if turn in (1, 3) and song["recorder"] > 0:
                add(out, blow(pitch(name), beats * beat * 0.94, rng), max(on, 0.0), 0.3 * song["recorder"])
            when += beats * beat
        assert abs(when - at - len(chords.split()) * song["beats"] * beat) < 1e-6, (part, when - at)
        at = when
    if song["drone"]:
        t = np.arange(len(out)) / RATE
        hz = pitch(song["drone"])
        hum = sum(np.sin(2 * np.pi * hz * k * t + k) / k ** 1.6 for k in (1, 2, 3, 4, 6))
        out += hum * 0.045 * np.clip(t / 3, 0, 1) * np.clip((length - 3 - t) / 3, 0, 1)
    return room(out, rng)


def chirps(rng, seconds, low, high, notes, every):
    """One bird's song: the same few sweeps, said again a little differently."""
    song = []
    for _ in range(notes):
        a, b = rng.uniform(low, high, 2)
        t = times(rng.uniform(0.05, 0.14))
        sweep = np.linspace(a, b, len(t)) * (1 + 0.02 * np.sin(2 * np.pi * 38 * t))
        song.append((np.sin(2 * np.pi * np.cumsum(sweep) / RATE) * np.hanning(len(t)), rng.uniform(0.02, 0.09)))
    out = np.zeros(int(seconds * RATE))
    at = rng.uniform(0, every)
    while at < seconds:
        when = at
        loud = rng.uniform(0.35, 1.0)
        for sound, gap in song:
            add(out, sound, when, loud, wrap=True)
            when += len(sound) / RATE + gap
        at += every * rng.uniform(0.6, 1.7)
    return out


def knock(rng, hz=420.0, seconds=0.16, hard=1.0):
    t = times(seconds)
    body = sum(np.sin(2 * np.pi * hz * r * t) * np.exp(-t * d) * a for r, d, a in ((1, 38, 1), (2.3, 60, 0.5), (3.9, 90, 0.3)))
    return body + band(rng, len(t), 900, 5000) * np.exp(-t * 180) * 0.35 * hard


def bell(hz, seconds=2.6):
    t = times(seconds)
    parts = ((0.5, 1.1, 0.35), (1, 1.6, 1), (1.19, 2.2, 0.5), (1.5, 2.8, 0.3), (2, 3.2, 0.45), (2.74, 5, 0.2), (3.76, 7, 0.12))
    return sum(np.sin(2 * np.pi * hz * r * t) * np.exp(-t * d) * a for r, d, a in parts) * np.minimum(t / 0.002, 1)


def loops():
    rng = np.random.default_rng(20)
    count = int(30 * RATE)
    out = {}
    out["wind"] = band(rng, count, 90, 520, 0.6) * drift(rng, count, 7, 0.25, 1.0)
    whistle = sum(band(rng, count, f, f * 1.05) * drift(rng, count, 9, 0.0, 1.0) ** 3 for f in (380, 560, 830))
    out["winter_wind"] = band(rng, count, 70, 420, 0.7) * drift(rng, count, 8, 0.35, 1.0) + whistle * 0.12
    birds = chirps(rng, 30, 2600, 4800, 5, 4.5) + 0.7 * chirps(rng, 30, 3800, 6800, 9, 7.0) + 0.55 * chirps(rng, 30, 1700, 2500, 2, 5.5)
    out["birds"] = birds + band(rng, count, 200, 900, 0.5) * 0.02
    t = np.arange(count) / RATE
    pulse = np.clip(np.sin(2 * np.pi * 27 * t), 0, 1) ** 2 * (np.sin(2 * np.pi * 1.5 * t) > -0.2)
    pulse = np.convolve(pulse, np.ones(48) / 48, "same")
    out["crickets"] = np.sin(2 * np.pi * 4300 * t) * pulse * drift(rng, count, 5, 0.3, 1.0) + 0.5 * np.sin(2 * np.pi * 3900 * t) * np.roll(pulse, 9000) * drift(rng, count, 6, 0.1, 1.0)
    rain = band(rng, count, 900, 7000, 0.2) * drift(rng, count, 5, 0.7, 1.0) * 0.5
    for _ in range(1400):
        drop = times(0.02)
        add(rain, np.sin(2 * np.pi * rng.uniform(1200, 4200) * drop) * np.exp(-drop * 260), rng.uniform(0, 30), rng.uniform(0.1, 0.8), wrap=True)
    out["rain"] = rain
    # A town at work: talk too far off to make out, hammers, an axe, a hen with an opinion.
    town = np.zeros(count)
    for low, high in ((180, 420), (260, 640), (320, 900)):
        syllables = np.clip(drift(rng, count, 110, -0.6, 1.0), 0, 1) ** 2
        town += band(rng, count, low, high) * syllables * drift(rng, count, 6, 0.1, 1.0) * 0.28
    for start in (2.2, 11.5, 19.0, 26.1):
        for i in range(int(rng.integers(4, 8))):
            add(town, knock(rng, rng.uniform(560, 620)), start + i * 0.42 + rng.normal(0, 0.012), rng.uniform(0.5, 0.8), wrap=True)
    for start in (6.8, 15.6, 23.4):
        for i in range(3):
            add(town, knock(rng, 210, 0.3), start + i * 1.05, 0.7, wrap=True)
    for start in (4.9, 17.7, 28.3):
        for i in range(4):
            cluck = times(0.07)
            add(town, np.sign(np.sin(2 * np.pi * (520 + 160 * i % 300) * cluck)) * np.hanning(len(cluck)) * 0.2, start + i * 0.19, 1.0, wrap=True)
    out["town"] = town
    return out


def effects():
    rng = np.random.default_rng(21)
    out = {}
    out["click"] = knock(rng, 900, 0.05, 0.5)
    page = times(0.16)
    out["page"] = band(rng, len(page), 1500, 6500) * np.hanning(len(page)) ** 2
    answer = np.zeros(int(1.4 * RATE))
    add(answer, knock(rng, 300), 0, 0.8)
    add(answer, pluck(pitch("D4"), 1.3), 0.03, 0.5)
    add(answer, pluck(pitch("A4"), 1.3), 0.09, 0.4)
    out["answer"] = room(answer, rng, 0.8)
    out["petition"] = room(bell(pitch("A5"), 1.8), rng, 1.0, 0.3)
    council = np.zeros(int(4.0 * RATE))
    add(council, bell(pitch("D4"), 3.4), 0)
    add(council, bell(pitch("D4"), 2.6), 1.2, 0.8)
    out["council"] = room(council, rng, 1.6, 0.35)
    built = np.zeros(int(1.8 * RATE))
    for i, at in enumerate((0.0, 0.2, 0.4)):
        add(built, knock(rng, 520 + 40 * i), at, 0.9)
    for i, name in enumerate(("G3", "D4", "G4", "B4")):
        add(built, pluck(pitch(name), 1.2), 0.58 + 0.03 * i, 0.4)
    out["built"] = room(built, rng, 0.9)
    family = np.zeros(int(2.4 * RATE))
    for i, name in enumerate(("D4", "F4", "A4", "D5")):
        add(family, pluck(pitch(name), 1.8), 0.11 * i, 0.55)
    out["family"] = room(family, rng)
    loss = np.zeros(int(3.0 * RATE))
    for i, name in enumerate(("A3", "F3", "D3")):
        add(loss, pluck(pitch(name), 2.2, 0.3), 0.42 * i, 0.7)
    out["loss"] = room(loss, rng, 1.8, 0.35)
    t = times(1.9)
    horn = np.zeros(len(t))
    for start, name in ((0.0, "D3"), (0.75, "A3")):
        s = np.clip(t - start, 0, None)
        swell = np.clip(s / 0.09, 0, 1) * np.clip((start + (0.65 if start == 0 else 1.1) - t) / 0.15, 0, 1)
        horn += sum(np.sin(2 * np.pi * pitch(name) * k * s) / k ** (1.0 + 0.5 * (1 - swell)) for k in range(1, 9)) * swell
    out["alarm"] = room(horn, rng, 1.5, 0.35)
    coin = np.zeros(int(0.9 * RATE))
    for i in range(4):
        add(coin, bell(rng.uniform(2600, 3900), 0.5) * np.exp(-times(0.5) * 7), 0.07 * i + rng.uniform(0, 0.03), 0.6)
    out["coin"] = coin
    return out


def save(folder, name, sound, peak):
    sound = sound - np.mean(sound)
    sound = np.tanh(sound / np.max(np.abs(sound)) * 1.15) / np.tanh(1.15) * peak
    with wave.open(str(folder / (name + ".wav")), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((sound * 32767).astype("<i2").tobytes())
    rms = 20 * np.log10(np.sqrt(np.mean(sound ** 2)) + 1e-9)
    seam = abs(sound[0] - sound[-1])
    print("%-16s %5.1f s  peak %.2f  loudness %6.1f dB  ends apart %.3f" % (name, len(sound) / RATE, np.max(np.abs(sound)), rms, seam))


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    folder.mkdir(parents=True, exist_ok=True)
    for name, song in TUNES.items():
        save(folder, "music_" + name, play_tune(song), 0.8)
    for name, sound in loops().items():
        save(folder, "loop_" + name, sound, 0.7)
    for name, sound in effects().items():
        save(folder, "fx_" + name, sound, 0.8)


if __name__ == "__main__":
    main()
