"""Capture the Starfall opening and cut a silent Theora loop, two volume
stems and a separate H.264 film. Uses Godot 4.7.2, Python, NumPy and FFmpeg.
Only run on a source checkout. The game never executes these tools.
"""
import argparse
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
RUNTIME = ROOT / "room_3d/opening"
FPS = 30
SECONDS = 45
SIZE = (1280, 720)
SAMPLE_RATE = 48_000
SAMPLES = SECONDS * SAMPLE_RATE
HANDLE = 10
OVERLAP = HANDLE * 2
SEAM = 3 * FPS + HANDLE
# Each shot has handles on both sides. The last column sets the width of
# the incoming dissolve in frames. Cut fastest on the flash in the mine.
REEL = (("sky", SEAM, 290, 0), ("market", 0, 200, 16), ("bridge", 0, 200, 14),
        ("road", 0, 200, 14), ("arch", 0, 95, 10), ("cast", 0, 125, 6),
        ("supper", 0, 200, 14), ("rain", 0, 200, 20), ("sky", 0, SEAM, 20))
# Measured gap between matching bars of Harvest Season, in stereo frames.
PERIOD = 2_086_138
PHRASE = 152.55
FFMPEG = ["ffmpeg", "-nostdin", "-v", "error", "-y"]
RAW = ["-f", "f32le", "-ar", str(SAMPLE_RATE), "-ac", "2"]


def capture(frames, godot, proof):
    frames.mkdir(parents=True)  # New directory, never overwrite a take.
    with tempfile.TemporaryDirectory(prefix="StarfallChecks-opening-") as scratch:
        home = Path(scratch)
        env = os.environ.copy()
        for key in ("USERPROFILE", "HOME", "APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME",
                    "XDG_STATE_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME"):
            (home / key).mkdir()
            env[key] = str(home / key)
        cmd = [godot, "--path", ROOT, "--windowed", "--resolution", "1280x720",
               "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy",
               "--disable-vsync", "--fixed-fps", "60", "--disable-render-loop",
               "--script", "res://tools/starfall/title_route.gd", "--",
               "--proof" if proof else "--record"]
        with (frames / "capture.log").open("wb") as stream:
            result = subprocess.run(cmd, cwd=ROOT, env=env, stdout=stream,
                                    stderr=subprocess.STDOUT, timeout=14400)
        log = (frames / "capture.log").read_text(encoding="utf-8", errors="replace")
        if (result.returncode or "ERROR:" in log or "failed false" not in log
                or "Godot Engine v4.7.2.stable" not in log):
            raise RuntimeError("Inspect capture.log\n" + log[-1400:])
        data = next(home.rglob("sky_0000.png")).parent
        for pattern in ("*.png", "*.wav", "*.mp3"):
            for path in data.glob(pattern):
                shutil.move(path, frames / path.name)


def stereo(path):
    data = subprocess.check_output(FFMPEG + ["-i", path, *RAW, "-"])
    return np.frombuffer(data, "<f4").reshape(-1, 2)


def smooth(t):
    u = np.clip(t, 0, 1)
    return u * u * (3 - 2 * u)


def level(signal, db):
    rms = np.sqrt(np.mean(signal ** 2))
    if not np.isfinite(rms) or rms < 1e-7:
        raise ValueError("Missing sound")
    return signal * (10 ** (db / 20) / rms)


def score(frames):
    # Overlap matching bars, then wrap inside an uncut bar. Resample once,
    # including handles to avoid padding the two ends with digital silence.
    start = round(PHRASE * SAMPLE_RATE)
    music = stereo(frames / "harvest.mp3")
    playback = round(PERIOD / SECONDS)
    period = playback * SECONDS
    piece = music[start:start + period].copy()
    overlap = 2 * SAMPLE_RATE
    fade = smooth(np.arange(overlap, dtype=np.float32) / overlap)[:, None]
    piece[-overlap:] += (music[start - overlap:start] - piece[-overlap:]) * fade
    pad = period // 2
    extended = np.concatenate((piece[-pad:], piece, piece[:pad]))
    length = round(SAMPLE_RATE * pad / playback)
    resampled = subprocess.check_output(
        FFMPEG + [*RAW, "-i", "-", "-af", f"asetrate={playback},aresample={SAMPLE_RATE}",
                  *RAW, "-"], input=extended.astype("<f4").tobytes())
    phrase = np.frombuffer(resampled, "<f4").reshape(-1, 2)[length:length + SAMPLES]
    t = np.arange(SAMPLES, dtype=np.float32) / SAMPLE_RATE
    swell = smooth(t / 7) - smooth((t - 37) / 8)
    return level(phrase, -23) * (.71 + .29 * swell[:, None])


def soundscape(frames):
    bed = np.zeros((SAMPLES, 2), np.float32)

    def place(name, start, db, seconds=None, fade=1., offset=0.):
        source = stereo(frames / (name + ".wav"))[round(offset * SAMPLE_RATE):]
        if seconds is not None:
            source = source[:round(seconds * SAMPLE_RATE)]
        samples = np.arange(len(source))
        distance = np.minimum(samples, len(source) - 1 - samples)
        ramp = smooth(distance / (fade * SAMPLE_RATE))
        bed[(samples + round(start * SAMPLE_RATE)) % SAMPLES] += level(source, db) * ramp[:, None]

    # Always one continuous bed across the cut back from night.
    place("leaves", 40.8, -36, 14., 2.)
    place("blackbird_1", .38, -37, fade=.09)
    place("robin_2", 3.45, -39, fade=.09)
    place("market", 4.9, -35, 8.4, 1.6)
    place("river", 10.4, -34, 9.1, 1.9)
    place("wind", 17.3, -36, 13.4, 2.7)
    place("leaves", 17.5, -38, 9., 1.4, 13.)
    place("tavern", 29.4, -36, 7.8, 1.2)
    place("hearth", 29.7, -35, 7.9, 1.4)
    place("rain", 34.8, -32, 9.8, 1.7)
    return bed


def encode_stems(frames, runtime):
    music, ambience = score(frames), soundscape(frames)
    if np.max(np.abs(music + ambience)) > .93:
        raise ValueError("Check output levels before encoding")
    for name, samples in (("music", music), ("ambience", ambience)):
        subprocess.run(FFMPEG + [*RAW, "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                                 runtime / (name + ".ogg")],
                       input=samples.astype("<f4").tobytes(), check=True)

def take(folder, name, first, end):
    for i in range(first, end):
        path = folder / f"{name}_{i:04d}.png"
        with path.open("rb") as image:
            image.seek(16)
            if struct.unpack(">II", image.read(8)) != SIZE:
                raise ValueError(f"Wrong frame size in {path}")
    cmd = FFMPEG + ["-threads", "2", "-start_number", str(first), "-i", folder / (name + "_%04d.png"),
                    "-frames:v", str(end - first), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    with subprocess.Popen(cmd, stdout=subprocess.PIPE) as decoder:
        w, h = SIZE
        for _ in range(first, end):
            rgb = decoder.stdout.read(w * h * 3)
            if len(rgb) != w * h * 3:
                raise ValueError(f"Short take {name}")
            yield np.frombuffer(rgb, np.uint8)
        if decoder.wait():
            raise RuntimeError("Decode failed on " + name)


def edit(folder):
    tail = []
    for name, begin, end, width in REEL:
        print("Editing", name, begin, end, flush=True)
        next_tail = []
        for i, rgb in enumerate(take(folder, name, begin, end)):
            if tail and i < OVERLAP:
                weight = smooth(.5 + (i + .5 - HANDLE) / width)
                rgb = (tail[i] * np.float32(1 - weight) + rgb * np.float32(weight) + .5).astype(np.uint8)
            if i >= end - begin - OVERLAP:
                next_tail.append(rgb)
            else:
                yield rgb
        tail = next_tail
    yield from tail


def film(frames, runtime, movie):
    # The player uses two existing audio buses. There is deliberately no
    # sound in the .ogv and no HUD, text or overlay in either encode.
    w, h = SIZE
    cmd = FFMPEG + ["-f", "rawvideo", "-pixel_format", "rgb24", "-video_size", f"{w}x{h}",
                    "-framerate", str(FPS), "-i", "-", "-i", runtime / "music.ogg",
                    "-i", runtime / "ambience.ogg",
                    "-filter_complex", "[1:a][2:a]amix=inputs=2:normalize=0[mix]",
                    "-map", "0:v", "-an", "-vf", "scale=out_color_matrix=bt601:out_range=tv,format=yuv420p",
                    "-c:v", "libtheora", "-q:v", "6", "-g", str(FPS * 2), runtime / "morning.ogv",
                    "-map", "0:v", "-map", "[mix]",
                    "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p",
                    "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                    "-c:v", "libx264", "-threads", "3", "-preset", "medium", "-crf", "17",
                    "-movflags", "+faststart", "-c:a", "aac", "-b:a", "192k",
                    "-metadata", "title=Starfall · A world of your own.",
                    "-metadata", "comment=In-game footage. Music: Harvest Season by RandomMind (CC0).",
                    movie]
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        count = 0
        for picture in edit(frames):
            encoder.stdin.write(picture)
            count += 1
        encoder.stdin.close()
        if encoder.wait() or count != FPS * SECONDS:
            raise RuntimeError(f"Check encodes ({count} frames)")
    for index, poster in ((SEAM, "first.jpg"), (190, "dawn.jpg")):
        subprocess.run(FFMPEG + ["-i", frames / f"sky_{index:04d}.png", "-frames:v", "1",
                                 "-q:v", "2", runtime / poster], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("proof", "record", "edit"))
    parser.add_argument("frames", type=Path, help="Scratch directory outside the project")
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--runtime", type=Path, default=RUNTIME)
    parser.add_argument("--movie", type=Path)
    args = parser.parse_args()
    where = args.frames.resolve()
    if where.is_relative_to(ROOT):
        parser.error("Keep the film negative outside the Godot project")
    if args.action != "edit":
        capture(where, args.godot, args.action == "proof")
        return
    if args.movie is None or args.movie.resolve().is_relative_to(ROOT):
        parser.error("Supply --movie with a path outside the game")
    args.runtime.mkdir(parents=True, exist_ok=True)
    encode_stems(where, args.runtime)
    film(where, args.runtime, args.movie)


if __name__ == "__main__":
    main()
