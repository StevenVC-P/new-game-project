"""The game's four season tunes: written out here as notes and played by recordings of a real harp, cello and violas.
No music model. The owner found the model's flute whistly and painful (2026-12-28) and these recordings much better.

    <python> scripts/dev/play_tunes.py [season ...] [--out FOLDER]      all four, or only those named

Needs numpy and PyAV; ComfyUI's Python has both:
C:/Users/steve/ComfyUI/ComfyUI_windows_portable/python_embeded/python.exe -s

The recordings are VSCO 2 Community Edition (Versilian Studios, CC0: free for any use). The 49 files used, 92 MB, are
fetched once into ~/.cache/vsco-2-ce, or the folder in VSCO. To change a tune, change its notes and run it again: the
same notes give the same tune. Every tune is measured, and one that whistles or hisses is refused.
"""
import os
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

try:
    import av
    import numpy as np
except ImportError as missing:
    sys.exit(f"{missing}: run this with a Python that has numpy and PyAV (see the top of this file)")

RATE = 48000
FOLDER = Path(__file__).resolve().parents[2] / "assets" / "audio"
RECORDINGS = Path(os.environ.get("VSCO", Path.home() / ".cache" / "vsco-2-ce"))
SOURCE = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/52ceb8232052f43e60090dbdccc6eff7d0252ac2/Strings/"
# instrument: (file name around the note, its notes, semitones from the note in the name to the note it sounds)
FILES = {
    "harp": ("Harp/KSHarp_{}.wav", "A2_mf A4_mf A6_mf B1_mf B3_mf B5_mf B6_mf C3_mf C5_mf D2_mf D4_mf D6_mf D7_f E1_f E3_mf E5_mf "
             "F2_mf F4_mf F6_mf F7_f G1_mp G3_mf G5_mf", 0),
    "cello": ("Cello Section/susvib/susvib_{}_v1_1.wav", "A2 B1 B3 C1 C3 D2 D4 E1 E3 F2 F4 G1 G3", 12),
    "viola": ("Viola Section/susvib/ViolaEns_susvib_{}_v1_1.wav", "A3 B2 B4 C2 C4 D2 D3 D5 E2 E4 F3 G2 G4", 12),
}

# A tune is parts, each a melody and the chords under it. A note is name:beats, a chord its lowest two notes:beats.
# Spring, autumn and winter open on the themes the owner heard and liked: the road, the stones and the hearth.
PARTS = {
    "road": ("G4:1 B4:.5 D5:1 E5:.5 D5:1.5 B4:1.5  C5:1 B4:.5 A4:1 F4:.5 G4:3  G4:1 B4:.5 D5:1 E5:.5 F5:1.5 D5:1.5  "
             "C5:.5 B4:.5 A4:.5 G4:1 A4:.5 G4:3",
             "G2+D3:1.5 G2+D3:1.5 G2+D3:3  F2+C3:3 G2+D3:3  G2+D3:3 F2+C3:3  C3+G3:1.5 D3+A3:1.5 G2+D3:3"),
    "road_opens": ("D5:1 E5:.5 G5:1 E5:.5 D5:3  C5:1 D5:.5 E5:1 C5:.5 D5:1.5 B4:1.5  D5:1 E5:.5 G5:1 A5:.5 G5:1.5 E5:1.5  "
                   "D5:.5 C5:.5 A4:.5 B4:1 A4:.5 G4:3",
                   "G2+D3:3 G2+D3:3  C3+G3:3 G2+D3:3  C3+G3:3 C3+G3:3  F2+C3:1.5 D3+A3:1.5 G2+D3:3"),
    "dance": ("D4:.5 G4:1 A4:.5 B4:1  C5:.5 B4:.5 A4:.5 G4:1.5  A4:1 B4:.5 A4:1 F#4:.5  D4:3  "
              "D4:.5 G4:1 A4:.5 B4:1  D5:1 C5:.5 B4:1 A4:.5  B4:.5 A4:.5 G4:.5 A4:1 F#4:.5  G4:3",
              "G2+D3:3  C3+G3:1.5 G2+D3:1.5  D3+A3:3  D3+A3:3  G2+D3:3  G2+D3:3  E2+B2:1.5 D3+A3:1.5  G2+D3:3"),
    "dance_turns": ("E4:1 G4:.5 C5:1.5  B4:1 A4:.5 G4:1.5  A4:1 B4:.5 C5:1 A4:.5  F#4:1.5 D4:1.5  "
                    "E4:1 G4:.5 C5:1.5  B4:1 C5:.5 D5:1.5  C5:.5 B4:.5 A4:.5 B4:1 A4:.5  G4:3",
                    "C3+G3:3  G2+D3:3  A2+E3:3  D3+A3:3  C3+G3:3  G2+D3:3  C3+G3:1.5 D3+A3:1.5  G2+D3:3"),
    "stones": ("A3:2 E4:2 D4:1 C4:1  E4:4 A3:2  G3:2 D4:2 C4:1 B3:1  A3:6  E4:2 A4:2 G4:1 E4:1  D4:4 C4:2  A3:2 E4:2 D4:1 B3:1  A3:6",
               "A2+E3:6  A2+E3:6  G2+D3:6  A2+E3:6  F2+C3:6  G2+D3:6  E2+B2:6  A2+E3:6"),
    "stones_lift": ("C5:2 B4:1 A4:1 G4:2  A4:2 E4:4  F4:2 A4:2 C5:2  B4:6  C5:2 D5:1 C5:1 A4:2  G4:2 E4:4  F4:2 E4:1 D4:1 B3:2  A3:6",
                    "C3+G3:6  A2+E3:6  F2+C3:6  E2+B2:6  F2+C3:6  C3+G3:6  D3+A3:3 E2+B2:3  A2+E3:6"),
    "hearth": ("D4:1 A4:2  G4:1 F4:1 E4:1  D4:3  D4:1 A4:2  C5:1 B4:1 G4:1  A4:3  C5:1 B4:1 A4:1  G4:2 E4:1  F4:1 G4:1 A4:1  E4:3  "
               "D4:1 A4:2  G4:1 F4:1 E4:1  D4:3",
               "D3+A3:3  G2+D3:3  D3+A3:3  D3+A3:3  G2+D3:3  A2+E3:3  C3+G3:3  C3+G3:3  F2+C3:3  A2+E3:3  D3+A3:3  G2+D3:3  D3+A3:3"),
    "hearth_warms": ("F4:1 G4:1 A4:1  C5:2 A4:1  G4:1 F4:1 G4:1  A4:3  D5:2 C5:1  A4:1 G4:1 F4:1  E4:1 F4:1 G4:1  E4:3  "
                     "D4:1 A4:2  G4:1 F4:1 E4:1  D4:3",
                     "F2+C3:3  F2+C3:3  C3+G3:3  F2+C3:3  D3+A3:3  D3+A3:3  C3+G3:3  A2+E3:3  D3+A3:3  C3+G3:3  D3+A3:3"),
}
# season: (beats a minute, beats to a bar, beats between the notes of a rolled chord, the parts in order, and where the
# cello and the violas come in, counted in parts). The harp always opens alone or nearly so.
TUNES = {
    "spring": (112, 3, 1.0, "road road road_opens road road_opens road", 1, 2),
    "summer": (126, 3, 0.5, "dance dance dance_turns dance_turns dance dance dance_turns dance", 1, 2),
    "autumn": (92, 6, 1.0, "stones stones_lift stones", 0, 1),
    "winter": (104, 3, 1.0, "hearth hearth hearth_warms hearth", 1, 2),
}
LOUDNESS = -19.0
# What hurt the owner's ears, as limits: how often one high tone may drown the rest (the model's winter tune: 34%), and
# how loud 2 to 10 kHz may be beside the whole, in dB (the first theme sketches: about -5).
MOST_WHISTLE = 0.10
MOST_HISS = -17.0


def get_pitch(note):
    """A note's number on the keyboard, 69 for the A at 440 Hz."""
    steps = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    return 12 * (int(note[-1]) + 1) + steps[note[0]] + note.count("#")


def read_line(text):
    """[(what, beats)] from a melody or a row of chords."""
    return [(what, float(beats)) for what, beats in (word.split(":") for word in text.split())]


def get_length(line):
    return sum(beats for _, beats in line)


def read_sound(path):
    with av.open(str(path)) as box:
        stream = box.streams.audio[0]
        to_float = av.AudioResampler(format="fltp", layout="stereo", rate=RATE)
        parts = [f.to_ndarray() for frame in box.decode(stream) for f in to_float.resample(frame)]
        parts += [f.to_ndarray() for f in to_float.resample(None)]
        return np.concatenate(parts, axis=1).T.astype(np.float64)


def write_mp3(path, sound):
    pcm = (np.clip(sound, -1, 1) * 32767).astype(np.int16)
    with av.open(str(path), "w") as box:
        stream = box.add_stream("libmp3lame", rate=RATE, layout="stereo")
        stream.bit_rate = 192000
        convert = av.AudioResampler(format="s16p", layout="stereo", rate=RATE)
        size = 1152 * 40
        for at in range(0, len(pcm), size):
            frame = av.AudioFrame.from_ndarray(np.ascontiguousarray(pcm[at:at + size].reshape(1, -1)), format="s16", layout="stereo")
            frame.sample_rate, frame.pts = RATE, at
            for ready in convert.resample(frame):
                box.mux(stream.encode(ready))
        box.mux(stream.encode(None))


def get_tuning(sound, named):
    """The pitch a recording really has: instruments are not tuned to a cent. Compares its overtones with the gaps between."""
    size = 262144
    middle = sound[RATE // 4:RATE // 4 + 65536].mean(axis=1)
    heights = np.abs(np.fft.rfft(middle * np.hanning(len(middle)), size))
    best = (-np.inf, named)
    for cents in range(-60, 61, 4):
        hz = 440 * 2 ** ((named + cents / 100 - 69) / 12)
        spots = [round(hz * k * size / RATE) for k in range(1, 9)]
        best = max(best, (sum(heights[s] for s in spots if s < len(heights)), named + cents / 100))
    return best[1]


def load_instrument(name):
    """[(pitch, sound)], each starting at its attack and as loud as the others."""
    pattern, notes, shift = FILES[name]
    out = []
    for note in notes.split():
        file = pattern.format(note)
        path = RECORDINGS / Path(file).name
        if not path.exists():
            RECORDINGS.mkdir(parents=True, exist_ok=True)
            part = path.with_suffix(".part")
            urllib.request.urlretrieve(SOURCE + urllib.parse.quote(file), part)
            part.replace(path)
        sound = read_sound(path)
        loud = np.abs(sound).max(axis=1)
        sound = sound[max(np.flatnonzero(loud > 0.03 * loud.max())[0] - RATE // 200, 0):]
        pitch = get_tuning(sound, get_pitch(re.match(r"[A-G]\d", note).group()) + shift)
        out.append((pitch, sound / np.sqrt(np.mean(sound[:RATE] ** 2))))
    return out


def sound_note(instrument, pitch, seconds, rise, fall):
    """One note, from the recording nearest to it."""
    near, sound = min(instrument, key=lambda one: abs(one[0] - pitch))
    step = 2 ** ((pitch - near) / 12)
    count = min(int((seconds + fall) * RATE), int((len(sound) - 2) / step))
    at = np.arange(count) * step
    whole = at.astype(int)
    rest = (at - whole)[:, None]
    note = sound[whole] * (1 - rest) + sound[whole + 1] * rest
    end = min(int(fall * RATE), count)
    note[-end:] *= (np.cos(np.linspace(0, np.pi, end))[:, None] + 1) / 2
    start = int(rise * RATE)
    if start:
        note[:start] *= np.linspace(0, 1, start)[:, None]
    return note


def add_room(sound, rng, seconds=1.9, wet=0.2):
    """The sound of a small hall, without its rumble or its brightness."""
    count = int(seconds * RATE)
    freqs = np.fft.rfftfreq(count, 1 / RATE)
    echo = np.fft.rfft(rng.normal(size=(count, 2)) * np.exp(-6.9 * np.arange(count) / count)[:, None], axis=0)
    echo = np.fft.irfft(echo * (freqs / (freqs + 180) / (1 + (freqs / 2600) ** 2))[:, None], count, axis=0)
    echo = np.concatenate([np.zeros((RATE // 50, 2)), echo / np.sqrt((echo ** 2).sum(axis=0))])
    size = 2 ** int(np.ceil(np.log2(len(sound) + len(echo))))
    out = wet * np.fft.irfft(np.fft.rfft(sound, size, axis=0) * np.fft.rfft(echo, size, axis=0), size, axis=0)[:len(sound) + len(echo)]
    out[:len(sound)] += sound
    return out


def finish(sound, seconds):
    """No rumble, soft highs, an even loudness, and peaks turned down rather than cut off, which would add grit."""
    freqs = np.fft.rfftfreq(len(sound), 1 / RATE)
    keep = 1 / (1 + (45 / np.maximum(freqs, 1e-3)) ** 6) / np.sqrt(1 + (freqs / 6500) ** 4)
    sound = np.fft.irfft(np.fft.rfft(sound, axis=0) * keep[:, None], len(sound), axis=0)[:int(seconds * RATE)]
    sound[-RATE * 5 // 2:] *= np.linspace(1, 0, RATE * 5 // 2)[:, None] ** 2
    sound *= 10 ** (LOUDNESS / 20) / np.sqrt(np.mean(sound ** 2))
    step, reach = RATE // 100, 6
    peaks = np.array([np.abs(sound[i:i + step]).max() for i in range(0, len(sound), step)])
    peaks = np.array([peaks[max(i - reach, 0):i + reach + 1].max() for i in range(len(peaks))])
    gain = np.minimum(1, 0.8 / np.maximum(peaks, 1e-6))
    shape = np.hanning(2 * reach + 3)[1:-1]
    gain = np.convolve(np.pad(gain, reach, mode="edge"), shape / shape.sum(), "valid")
    return sound * np.interp(np.arange(len(sound)), np.arange(len(gain)) * step + step / 2, gain)[:, None]


def play_tune(name, band):
    bpm, bar, roll, order, cello_from, viola_from = TUNES[name]
    rng = np.random.default_rng(sum(map(ord, name)))
    beat, order = 60 / bpm, order.split()
    parts = [tuple(map(read_line, PARTS[part])) for part in order]
    for part, (melody, chords) in zip(order, parts):
        if get_length(melody) != get_length(chords):
            sys.exit(f"{part}: the melody has {get_length(melody)} beats and its chords {get_length(chords)}")
    total = sum(get_length(melody) for melody, _ in parts)
    mix = np.zeros((int((total * beat + 7) * RATE), 2))

    def put(note, at, loud, side):
        start = int((at * beat + 0.15 + abs(rng.normal(0, 0.011))) * RATE)  # hands are never quite together
        note = note[:len(mix) - start]
        mix[start:start + len(note)] += note * loud * np.array([1 - side, 1 + side])

    began = 0.0
    for i, (melody, chords) in enumerate(parts):
        length, last = get_length(melody), i == len(parts) - 1
        at = 0.0
        for j, (note, beats) in enumerate(melody):
            # A string a semitone from the next note is damped as that one sounds, or the two blur into a sour ring.
            sour = j + 1 < len(melody) and abs(get_pitch(melody[j + 1][0]) - get_pitch(note)) == 1
            held, fall = (beats * beat, 0.12) if sour else (max(beats * beat * 2.2, 1.6), 0.5)
            loud = (1.0 if at % bar == 0 else 0.84) * (0.8 if last and length - at - beats <= 3 else 1.0) * rng.uniform(0.92, 1.05)
            put(sound_note(band["harp"], get_pitch(note), held, 0, fall), began + at, 0.30 * loud, -0.12)
            if i >= viola_from and beats >= 1:
                put(sound_note(band["viola"], get_pitch(note) - 12, beats * beat * 0.98, 0.12, 0.35), began + at, 0.085, 0.25)
            at += beats
        at = 0.0
        for chord, beats in chords:
            low, high = map(get_pitch, chord.split("+"))
            for j, later in enumerate(np.arange(0, beats, roll)):
                loud = (1 if j == 0 else 0.7 if roll >= 1 else 0.5) * rng.uniform(0.9, 1.05)
                put(sound_note(band["harp"], [low, high, low + 12][j % 3], 2.2, 0, 0.6), began + at + later, 0.15 * loud, -0.05)
            if i >= cello_from:
                put(sound_note(band["cello"], low, beats * beat * 0.98, 0.18, 0.5), began + at, 0.10, 0.15)
            at += beats
        began += length
    return finish(add_room(mix, rng), total * beat + 5.5)


def measure(sound):
    """(how often one high tone holds more than half of all the sound, how loud 2 to 10 kHz is beside the whole in dB)"""
    size = 8192
    freqs, window, mono = np.fft.rfftfreq(size, 1 / RATE), np.hanning(size), sound.mean(axis=1)
    power = np.array([np.abs(np.fft.rfft(mono[i:i + size] * window)) ** 2 for i in range(0, len(mono) - size, size // 2)])
    high = np.flatnonzero((freqs >= 700) & (freqs < 4000))
    tops = power[:, high].argmax(axis=1) + high[0]
    held = [row[top - 3:top + 4].sum() / (row.sum() + 1e-12) for row, top in zip(power, tops)]
    return float(np.mean(np.array(held) > 0.5)), float(10 * np.log10(power[:, (freqs >= 2000) & (freqs < 10000)].sum() / power.sum()))


def main():
    asked, folder = sys.argv[1:], FOLDER
    if "--out" in asked:
        at = asked.index("--out")
        folder = Path(asked[at + 1])
        del asked[at:at + 2]
        folder.mkdir(parents=True, exist_ok=True)
    unknown = set(asked) - set(TUNES)
    if unknown:
        sys.exit("no such tune: " + ", ".join(sorted(unknown)))
    band = {name: load_instrument(name) for name in FILES}
    refused = []
    for name in asked or TUNES:
        sound = play_tune(name, band)
        whistle, hiss = measure(sound)
        fine = whistle <= MOST_WHISTLE and hiss <= MOST_HISS
        print(f"{name}: {len(sound) / RATE:.0f} s | whistle {whistle:.0%} | highs {hiss:.0f} dB | {'written' if fine else 'REFUSED'}")
        if fine:
            write_mp3(folder / f"music_{name}.mp3", sound)
        else:
            refused.append(name)
    if refused:
        sys.exit("these would hurt to listen to: " + ", ".join(refused))


if __name__ == "__main__":
    main()
