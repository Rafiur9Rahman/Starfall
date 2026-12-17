"""Prepare the CC0 sources listed in room_3d/audio/SOURCES.md.

Usage: python tools/audio/prepare_town.py <source-folder> <output-folder>
Dependencies: numpy, scipy, soundfile. No internet or Godot installation needed.
"""
from pathlib import Path
import hashlib
import sys

import numpy as np
import soundfile as sf
from scipy import signal

RATE = 24000
LOOP_OVERLAP = 2
MAX_PEAK = 0.75
# Freesound IDs and SHA-256 of the specific HQ MP3s used for the cuts.
SOURCES = {
    648483: "3508b58e882d9cf7e7bf4c22cd497ad9fe022725c7d03f0062d51f2849ed9390",
    872737: "784d2aecd19a494d5fa85e2c5d3641860fd2e63b3d74823e15217a99e51f45ce",
    611469: "d0c9a36ceb719f062d0132662d7b55593f13e2ec2acb73a052f6c4571a4b697e",
    386107: "01ebecc2bb97723c968970069477e62eb60802726f7baa8a999acd5f85b7fe78",
    345622: "ea4ebca9af670682a2f6435896c3610f8bb87be86f7de92d130bb2ac880ff1cf",
    368386: "9341682ab02468e12d6b753dbbc9a63f73df9b47a8506b8e4df694972ce79ca0",
    429038: "9a45b1ab4be6cb9d9a3756cf19ead207fef820b99ff64a0d8fdef0f90a4ad269",
    213282: "427533376cda21de1a6c77a36d784501cbec9d750bebdacbc4f96f2329d52cca",
    546058: "c78dc2641b1e5a60968f2a2a824cc0c75f29887bf54abeb39319769ce37acfd3",
}
# ID, in/out points in seconds, high pass, low pass, release.
CUTS = {
    "alto":   (368386, .36, 1.22, 110, 9400, .09),
    "tenor":  (429038, .07, .96, 80, 9400, .06),
    "bass":   (213282, .05, .78, 100, 9400, .06),
    "bright": (546058, 1.19, 2.24, 100, 9400, .08),
    "belfry": (611469, 1.01, 5.48, 110, 4800, 1.0),
    "drum":   (345622, 0, .46, 42, 8400, .19),
}
# Use two different excerpts for each crowd to diffuse distinct conversations.
CROWDS = {
    "market": (648483, 13, 77, 41, 135, 6400),
    "tavern": (872737, 12, 71, 39, 115, 5200),
}
# Offset the last three real blows to make a compact hammering phrase.
BLOWS = [(2.95, 0, .86), (5.95, .53, 1.0), (8.95, 1.24, .78)]


def excerpt(folder, number, start, end, low, high):
    with sf.SoundFile(folder / f"{number}.mp3") as f:
        rate = f.samplerate
        f.seek(round(start * rate))
        raw = f.read(round((end-start) * rate), always_2d=True)
    audio = signal.resample_poly(raw, RATE, rate, axis=0)
    sos = signal.butter(2, [low, high], fs=RATE, btype="bandpass", output="sos")
    return signal.sosfilt(sos, audio, axis=0)


def fade(audio, seconds):
    attack = round(.003 * RATE)
    tail = round(seconds * RATE)
    audio[:attack] *= np.linspace(0, 1, attack)
    audio[-tail:] *= np.linspace(1, 0, tail)
    return audio


def crowd(folder, number, first, second, duration, low, high):
    layers = []
    for start in (first, second):
        x = excerpt(folder, number, start, start+duration+LOOP_OVERLAP, low, high)
        layers.append(x / np.sqrt(np.mean(x*x)))
    a, b = layers
    if a.shape[1] == 1:
        mix = np.column_stack((a+.53*b, b+.53*a))
    else:
        mix = a + .85*b[:, ::-1]
    # Soften close glass clinks and mic bumps before the equal-power splice.
    mix = np.tanh(mix / 5.0)
    overlap = RATE * LOOP_OVERLAP
    angle = np.linspace(0, np.pi/2, overlap)[:, None]
    mix[:overlap] = mix[-overlap:]*np.cos(angle) + mix[:overlap]*np.sin(angle)
    return mix[:-overlap]


def save(dest, label, audio):
    audio *= MAX_PEAK / np.max(np.abs(audio))
    sf.write(dest / (label+".wav"), audio, RATE, subtype="PCM_16")
    print(f"{label:8} {len(audio)/RATE:6.2f}s  {10*np.log10(np.mean(audio**2)):5.1f} dBFS RMS")


def prepare(folder, dest):
    for number, expected in SOURCES.items():
        path = folder / f"{number}.mp3"
        if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
            raise ValueError(f"Source changed, check licence and edit points for {path}")
    dest.mkdir(exist_ok=True, parents=True)
    for label, params in CROWDS.items():
        save(dest, label, crowd(folder, *params))
    for label, (*params, release) in CUTS.items():
        mono = excerpt(folder, *params).mean(axis=1)
        save(dest, label, fade(mono, release))
    hammer = np.zeros(round(RATE * 2.3))
    for start, offset, gain in BLOWS:
        hit = excerpt(folder, 386107, start, start+1, 120, 6500).mean(axis=1)
        index = round(offset * RATE)
        hammer[index:index+len(hit)] += gain * fade(hit, .35)
    save(dest, "anvil", hammer)


if __name__ == "__main__":
    prepare(Path(sys.argv[1]), Path(sys.argv[2]))
