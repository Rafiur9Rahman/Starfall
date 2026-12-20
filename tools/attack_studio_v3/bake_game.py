"""Split the approved takes after running make_sound.py. Offline only.

The Studio composites include fixed-time impacts. Re-render the original noise
stream without its impact cues, subtract to recover each hit, and keep the
original introductions, releases, recovery tails and loop. Running these
together on the reference frame reproduces that take. Gameplay can instead
play silence, wood or metal at the point of actual contact.
"""
from pathlib import Path
import numpy as np
import make_sound as studio

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "Studio/sound"
OUTPUT = ROOT / "Captures/game"
FRAME = studio.FRAME
CUTS = ("single_cut", "twin_cut", "crosscut")
CONTACT = (40, 76, 117)
MOVES = ("crosscut", "willow_shot", "starbolt")
# Inclusive cue *start* frames (including subframes) from synth.draw / synth.cast.
HITS = (((40, 45), (76, 81), (117, 122)), ((165, 167),), ((90, 99),))
DELAYS = ((.037, .074), (.082, .065), (.146, .039), (.219, .031), (.312, .028))


def read(name):
    return np.fromfile(SOURCE / (name + ".pcm"), dtype="<i2").reshape(-1, 2).astype(np.int32)


def write(name, data):
    if np.max(np.abs(data)) > 32767:
        raise ValueError("clipping " + name)
    (OUTPUT / (name + ".pcm")).write_bytes(data.astype("<i2").tobytes())


def render(dry):
    wet = dry.copy()
    for delay, gain in DELAYS:
        n = round(delay * studio.RATE)
        wet[n:] += gain * dry[:-n, ::-1]
    result = np.tanh(wet * 1.15) * .88
    result[-3600:] *= np.linspace(1, 0, 3600)[:, None]
    return (32767 * result).round().astype(np.int32)


def split(index, name):
    raw = read(name)
    studio.buf = np.zeros_like(raw, dtype=float)
    original = studio.at
    # Keep the RNG and all the original functions, including stereo panning.
    def movement(time, wave, pan=0.):
        if not any(a <= time <= b for a, b in HITS[index]):
            original(time, wave, pan)
    state = studio.RNG.bit_generator.state
    studio.synth(index)
    np.testing.assert_array_equal(raw, render(studio.buf))
    studio.RNG.bit_generator.state = state
    studio.buf.fill(0)
    studio.at = movement
    studio.synth(index)
    studio.at = original
    return raw - render(studio.buf)


def contact(bank, start, stop):
    signal = bank[start * FRAME:stop * FRAME].copy()
    # Avoid an audible cut when the next attack starts.
    fade = FRAME * 2
    signal[-fade:] = (signal[-fade:] * np.linspace(1, 0, fade)[:, None]).round()
    return signal


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    blade, bow, staff = [split(i, name) for i, name in enumerate(MOVES)]
    for i, (cut, start, end) in enumerate(zip(CUTS, CONTACT, (76, 117, 165))):
        raw = read(cut)
        guard = read("parry_" + str(i + 1))
        # Remove only the contacts present in this branch. Short takes have
        # their own return swooshes and foot placements after the join.
        miss = raw.copy()
        for strike in range(i + 1):
            tick = CONTACT[strike]
            sound = contact(blade, tick, (76, 117, 165)[strike])
            miss[tick * FRAME:tick * FRAME + len(sound)] -= sound
        write(cut, miss)
        write("hit_" + str(i + 1), contact(blade, start, end))
        write("block_" + str(i + 1), contact(guard - miss, start, end))
    for name, effect, tick, stop in (("willow_shot", bow, 165, 215), ("starbolt", staff, 90, 154)):
        strike = contact(effect, tick, stop)
        write(name + "_hit", strike)
        for version in (name, "willow_call") if name == "willow_shot" else (name,):
            raw = read(version)
            air = raw.copy()
            air[tick * FRAME:stop * FRAME] -= strike
            write(version, air)
    write("hold", read("hold"))
    print("10 approved banks split into 15 gameplay streams in", OUTPUT)


if __name__ == "__main__":
    main()
