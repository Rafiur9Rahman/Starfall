"""Prepare Starfall's field recordings and Foley. See room_3d/audio/SOURCES.md."""
import hashlib
from pathlib import Path
import sys

import numpy as np
import soundfile as sf

from prepare_town import RATE, excerpt, fade

# Specific Freesound HQ files used to set the edit points below.
SOURCES = {
    167034: "e96de7229dd13c42798e8bdad265123d4e1d1377135c9c54c829fe4c7cd3ed55",
    221515: "08af7f55f0bb51c9f43eb7b3b71071529576eb74812cc000a93d9c6957a7c135",
    271930: "29b755a132a555316303c01589820cad9ac861ee344c794c7070e09a5bcfceb3",
    273365: "0c603f2f867f874bebf92ff1f08893259b859b8149cb97eac8dee3784d1c5b68",
    319207: "47efadbb82c477a908a4942402ad474e0f9850064329ef8432db8bdad7d3d5b6",
    365037: "0f4e12a84a6a36532b982940a8a9a075ad96397bdedf4ddcfd2685948efd4e7a",
    403051: "e83241dd2780ebb9771e6163deac01e731c2d0d9cea8f987755df45fbaa681e6",
    434024: "fb755243c91f801cf8145cdc74f276f82f22f37cab4b15063991e3d5d709e127",
    465687: "bf335a9b13d4970d4dbe85498be18cd2df1b910ad871bb07c7f669f367c164f3",
    485110: "77754e7ccf1b134747c642d90a4a3fa3fe4ad1be1aa4e34b71fd8c953f2487dd",
    517419: "ad13f4dc744af3e90210900326ec02cc7aacccaa4bf2c0923cc176728020c215",
    521587: "13657d6ebcce7616163ff2aae46c8f55bf337ea92e7ce8f1d710a5b2c4a96f36",
    521590: "62a89ab50b329495d917a553846795f967c76391aaed5a28419781adcd41efdf",
    573654: "23d40436fe798f45e6c48f8405e0e99664e502e6be0f35351f2374998bdbd516",
    584269: "7b9d46c587902cd2cb2a65b2bbf69ba8c870b568e16c812ed094a60a0660e723",
    692071: "962d375ac2ebec95beb30028b4e568147526e848f899722812c24f831dc90417",
    717579: "1b865f4c06b59a6db2d8168dd0033fefaeb5310b84a085e08f71771dde12023b",
    811988: "1c5dcd7e0e91e8108b0269e894b4e6bdc7cfd047813f6d909d4fd2889e5dc1ab",
    830497: "e17c98e5c97a43eeddb7c57b7ca32447a769049d1e6b5799a24575b841d6fd43",
    839096: "05d0bf1e314d8b02b86379d54c663e7f222489beebeba8d2c623c4817060cd5a",
    840192: "a63ccc0591dc799d428148c83c4602d61be2675a8c5400ca0f1f40daec03ee9b",
    873141: "f14cd9904f970863579c5a0a44bebe361963e0b744c728d5c12ca4dabbfbf645",
}
# ID, start (s), finished loop length (s), high/low cuts (Hz), target RMS (dBFS).
LOOPS = {
    "wind": (319207, .55, 18, 60, 1900, -18),
    "leaves": (403051, 24, 26, 560, 8900, -19),
    "river": (517419, 8, 32, 65, 8600, -18),
    "rain": (167034, 1, 22, 120, 9600, -18),
    "hearth": (717579, 9, 34, 80, 8000, -22),
}
CROSSFADE = 2
SHALLOWS = (584269, 18, 170, 7500)
SHALLOWS_LEVEL = .28
LOOP_LIMIT = .72

# ID, start, end, high/low cuts, release (s). All times refer to source files.
CUES = {
    "hinge": (830497, 3.96, 4.83, 75, 6700, .13),
    "shut": (830497, 1.705, 2.33, 65, 7500, .14),
    "locked": (873141, .135, 1.12, 85, 7800, .10),
    "seat": (465687, 16.96, 17.81, 100, 5800, .17),
    "lid": (573654, .15, 1.59, 80, 7000, .15),
    "coins": (692071, 0, .81, 140, 9500, .12),
    "keys": (485110, 1.735, 2.72, 200, 9200, .07),
    "bell": (221515, .23, 2.83, 280, 8800, .65),
    "paper": (840192, .145, 1.17, 165, 8600, .12),
    "pour": (839096, 4.84, 7.15, 135, 8300, .33),
    "strike": (365037, .012, 1.47, 150, 9600, .24),
}
CUE_PEAK = .72
# Complete phrases, including the gaps between syllables.
BIRDS = {
    "blackbird": (811988, [(4.47, 8.26), (14.1, 17.48), (27.15, 29.35), (33, 35.39)]),
    "robin": (434024, [(5.12, 6.91), (7.4, 9.46), (10, 11.81), (14.85, 16.85)]),
}
BIRD_BAND = (1050, 9800)
BIRD_PEAK = .43
BIRD_FADE = .10
# Boot contact times, with a small lead-in so the attack survives the edit.
# The carpet's high-frequency brushing is softer than the heel on boards.
STEPS = {
    "stone": (521590, [.101, .698, 1.261, 1.813, 2.402, 3.020], 58, 8000, .62),
    "grass": (521587, [.109, .808, 1.497, 2.283, 3.061, 3.802], 67, 8900, .49),
    "wood": (273365, [3.539, 5.194, 6.093, 7.045, 8.862, 9.739], 68, 6900, .63),
    "rug": (271930, [10.07, 11.40, 12.13, 13.27, 14.36, 16.14], 85, 2600, .32),
}
STEP_LEAD = .037
STEP_TAIL = .29
STEP_RELEASE = .115


def rms(audio):
    return np.sqrt(np.mean(audio**2))


def loop(folder, name, number, start, length, low, high, level):
    end = start + length + CROSSFADE
    audio = excerpt(folder, number, start, end, low, high)
    if name == "river":
        # A quieter close brook gives the river's broad wash some detail.
        stream, offset, lo, hi = SHALLOWS
        ripple = excerpt(folder, stream, offset, offset+length+CROSSFADE, lo, hi)
        audio += ripple * (SHALLOWS_LEVEL * rms(audio) / rms(ripple))
    # The end continues directly into the start of the overlap. Sum with
    # equal power so uncorrelated recordings don't dip at the wrap.
    n = RATE * CROSSFADE
    angle = np.linspace(0, np.pi/2, n)[:, None]
    audio[:n] = audio[-n:]*np.cos(angle) + audio[:n]*np.sin(angle)
    audio = audio[:-n]
    gain = 10**(level/20) / rms(audio)
    return LOOP_LIMIT * np.tanh(audio * gain / LOOP_LIMIT)


def write(dest, name, audio, peak=None):
    if not np.isfinite(audio).all() or rms(audio) <= 0:
        raise ValueError(f"Invalid recording for {name}")
    if peak is not None:
        audio *= peak / np.max(np.abs(audio))
    sf.write(dest / f"{name}.wav", audio, RATE, subtype="PCM_16")


def prepare(folder, dest):
    for number, expected in SOURCES.items():
        path = folder / f"{number}.mp3"
        if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
            raise ValueError(f"Check changed source, licence and cut points for {path}")
    dest.mkdir(parents=True, exist_ok=True)
    for name, params in LOOPS.items():
        write(dest, name, loop(folder, name, *params))
    for name, (*params, release) in CUES.items():
        audio = excerpt(folder, *params).mean(axis=1)
        write(dest, name, fade(audio, release), CUE_PEAK)
    for species, (number, phrases) in BIRDS.items():
        for index, (start, end) in enumerate(phrases):
            audio = excerpt(folder, number, start, end, *BIRD_BAND).mean(axis=1)
            write(dest, f"{species}_{index}", fade(audio, BIRD_FADE), BIRD_PEAK)
    for floor, (number, contacts, low, high, peak) in STEPS.items():
        for index, at in enumerate(contacts):
            audio = excerpt(folder, number, at-STEP_LEAD, at+STEP_TAIL, low, high)
            write(dest, f"{floor}_{index}", fade(audio.mean(axis=1), STEP_RELEASE), peak)


if __name__ == "__main__":
    prepare(Path(sys.argv[1]), Path(sys.argv[2]))
