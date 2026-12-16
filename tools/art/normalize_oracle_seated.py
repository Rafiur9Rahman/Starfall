"""Extract and normalize the Oracle's dedicated seated pose sheet.

The generated source is a two-column concept: front/down seated on the left,
left-facing seated on the right. This tool removes its baked neutral
checkerboard, gives both poses one shared scale/baseline, and mirrors the side
pose for the right-facing runtime cell.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path

from PIL import Image, ImageEnhance


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SOURCE = PROJECT_ROOT / "art/source/characters/oracle_seated_concept_v01.png"
EXTRACTED_SOURCE = PROJECT_ROOT / "art/source/characters/oracle_seated_extracted_v01.png"
REFERENCE_SHEET = PROJECT_ROOT / "art/characters/oracle_sheet.png"
OUTPUT = PROJECT_ROOT / "art/characters/oracle_seated_sheet.png"
PREVIEW = PROJECT_ROOT / "art/source/characters/oracle_seated_sheet_native_preview.png"

COLS = 3
CELL = 32
TARGET_HEIGHT = 27
BASELINE = 31
PALETTE_COLOURS = 112


def _is_connected_backdrop(red: int, green: int, blue: int) -> bool:
    """The source has a nearly white RGB checkerboard, not real alpha."""
    return min(red, green, blue) >= 224 and max(red, green, blue) - min(red, green, blue) <= 18


def _extract_checkerboard() -> Image.Image:
    image = Image.open(SOURCE).convert("RGBA")
    width, height = image.size
    pixels = image.load()
    background = bytearray(width * height)
    queue: deque[tuple[int, int]] = deque()

    def enqueue(x: int, y: int) -> None:
        index = y * width + x
        if background[index]:
            return
        red, green, blue, _alpha = pixels[x, y]
        if not _is_connected_backdrop(red, green, blue):
            return
        background[index] = 1
        queue.append((x, y))

    for x in range(width):
        enqueue(x, 0)
        enqueue(x, height - 1)
    for y in range(height):
        enqueue(0, y)
        enqueue(width - 1, y)

    while queue:
        x, y = queue.popleft()
        if x > 0:
            enqueue(x - 1, y)
        if x + 1 < width:
            enqueue(x + 1, y)
        if y > 0:
            enqueue(x, y - 1)
        if y + 1 < height:
            enqueue(x, y + 1)

    extracted = image.copy()
    out = extracted.load()
    for y in range(height):
        for x in range(width):
            if background[y * width + x]:
                out[x, y] = (0, 0, 0, 0)
            else:
                red, green, blue, _alpha = out[x, y]
                out[x, y] = (red, green, blue, 255)
    extracted.save(EXTRACTED_SOURCE, optimize=True)
    return extracted


def _crop_pose(source: Image.Image, column: int) -> Image.Image:
    half_width = source.width // 2
    start = column * half_width
    end = source.width if column == 1 else start + half_width
    pose = source.crop((start, 0, end, source.height))
    bounds = pose.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError(f"seated source column {column} contains no figure")
    return pose.crop(bounds)


def _reference_palette() -> Image.Image:
    reference = Image.open(REFERENCE_SHEET).convert("RGBA")
    colours = [
        (red, green, blue)
        for red, green, blue, alpha in reference.get_flattened_data()
        if alpha >= 96
    ]
    if not colours:
        raise ValueError("Oracle walk sheet has no opaque palette pixels")
    samples = Image.new("RGB", (len(colours), 1))
    samples.putdata(colours)
    return samples.quantize(
        colors=PALETTE_COLOURS,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE,
    )


def _normalize_pose(pose: Image.Image, scale: float, palette: Image.Image) -> Image.Image:
    size = (
        max(1, round(pose.width * scale)),
        max(1, round(pose.height * scale)),
    )
    fitted = pose.resize(size, Image.Resampling.LANCZOS)
    fitted = ImageEnhance.Color(fitted).enhance(1.02)
    fitted = ImageEnhance.Contrast(fitted).enhance(1.04)
    fitted = ImageEnhance.Sharpness(fitted).enhance(1.25)
    alpha = fitted.getchannel("A").point(lambda value: 255 if value >= 96 else 0)
    colour = fitted.convert("RGB").quantize(palette=palette, dither=Image.Dither.NONE).convert("RGBA")
    colour.putalpha(alpha)
    bounds = colour.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError("normalized seated pose became fully transparent")
    return colour.crop(bounds)


def _place(sheet: Image.Image, pose: Image.Image, column: int) -> None:
    x = column * CELL + (CELL - pose.width) // 2
    y = BASELINE - pose.height
    sheet.alpha_composite(pose, (x, y))


def _save_preview(sheet: Image.Image) -> None:
    scale = 8
    checker = Image.new("RGB", (COLS * CELL, CELL), (37, 31, 52))
    pixels = checker.load()
    for y in range(CELL):
        for x in range(COLS * CELL):
            if ((x // 4) + (y // 4)) % 2:
                pixels[x, y] = (52, 43, 70)
    checker.paste(sheet, (0, 0), sheet)
    checker.resize((COLS * CELL * scale, CELL * scale), Image.Resampling.NEAREST).save(
        PREVIEW, optimize=True
    )


def main() -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    EXTRACTED_SOURCE.parent.mkdir(parents=True, exist_ok=True)
    extracted = _extract_checkerboard()
    front_source = _crop_pose(extracted, 0)
    side_source = _crop_pose(extracted, 1)
    shared_scale = TARGET_HEIGHT / max(front_source.height, side_source.height)
    palette = _reference_palette()
    front = _normalize_pose(front_source, shared_scale, palette)
    left = _normalize_pose(side_source, shared_scale, palette)
    right = left.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    sheet = Image.new("RGBA", (COLS * CELL, CELL), (0, 0, 0, 0))
    _place(sheet, front, 0)
    _place(sheet, left, 1)
    _place(sheet, right, 2)
    sheet.save(OUTPUT, optimize=True)
    _save_preview(sheet)

    print(f"saved {EXTRACTED_SOURCE.relative_to(PROJECT_ROOT)}")
    print(f"saved {OUTPUT.relative_to(PROJECT_ROOT)} {sheet.size}")
    print(f"saved {PREVIEW.relative_to(PROJECT_ROOT)}")


if __name__ == "__main__":
    main()
