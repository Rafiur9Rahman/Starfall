"""Normalize the three named clients' dedicated seated pose sheets.

Each generated v02 source has front/down, left-profile and back/up seated poses
on a magenta chroma-key background. This tool removes that backdrop, keeps the
largest connected figure in each third, maps colours through the matching walk
sheet, and emits a four-cell runtime row: down, left, mirrored right, up.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SOURCE_ROOT = PROJECT_ROOT / "art/source/characters"
RUNTIME_ROOT = PROJECT_ROOT / "art/characters"
CELL = 32
COLS = 4
BASELINE = 31
PALETTE_COLOURS = 112

CHARACTERS = {
    "mara": {"target_height": 27},
    "rook": {"target_height": 23},
    "calyx": {"target_height": 24},
}


def _foreground_mask(image: Image.Image) -> np.ndarray:
    """Reject the generated source's saturated magenta family."""
    rgb = np.asarray(image.convert("RGB"), dtype=np.int16)
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    magenta = (
        (red > 80)
        & (blue > 80)
        & (green < 115)
        & (np.minimum(red, blue) - green > 48)
        & (np.abs(red - blue) < 95)
    )
    return ~magenta


def _largest_component(mask: np.ndarray) -> np.ndarray:
    """Discard isolated generator specks without eroding the character edge."""
    height, width = mask.shape
    seen = np.zeros(mask.shape, dtype=bool)
    best: list[tuple[int, int]] = []
    for y in range(height):
        for x in range(width):
            if not mask[y, x] or seen[y, x]:
                continue
            seen[y, x] = True
            queue: deque[tuple[int, int]] = deque([(x, y)])
            component: list[tuple[int, int]] = []
            while queue:
                px, py = queue.popleft()
                component.append((px, py))
                for nx, ny in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
                    if (
                        0 <= nx < width
                        and 0 <= ny < height
                        and mask[ny, nx]
                        and not seen[ny, nx]
                    ):
                        seen[ny, nx] = True
                        queue.append((nx, ny))
            if len(component) > len(best):
                best = component
    if not best:
        raise ValueError("source pose contains no foreground component")
    result = np.zeros(mask.shape, dtype=bool)
    for x, y in best:
        result[y, x] = True
    return result


def _extract_poses(source_path: Path, extracted_path: Path) -> list[Image.Image]:
    source = Image.open(source_path).convert("RGBA")
    extracted = Image.new("RGBA", source.size, (0, 0, 0, 0))
    poses: list[Image.Image] = []
    for column in range(3):
        start = round(source.width * column / 3)
        end = round(source.width * (column + 1) / 3)
        region = source.crop((start, 0, end, source.height))
        mask = _largest_component(_foreground_mask(region))
        rgba = np.asarray(region, dtype=np.uint8).copy()
        rgba[..., 3] = np.where(mask, 255, 0).astype(np.uint8)
        isolated = Image.fromarray(rgba, "RGBA")
        bounds = isolated.getchannel("A").getbbox()
        if bounds is None:
            raise ValueError(f"{source_path.name} pose {column} is empty")
        pose = isolated.crop(bounds)
        poses.append(pose)
        extracted.alpha_composite(isolated, (start, 0))
    extracted.save(extracted_path, optimize=True)
    return poses


def _palette(reference_path: Path) -> Image.Image:
    reference = Image.open(reference_path).convert("RGBA")
    colours = [
        (red, green, blue)
        for red, green, blue, alpha in reference.get_flattened_data()
        if alpha >= 96
    ]
    samples = Image.new("RGB", (len(colours), 1))
    samples.putdata(colours)
    return samples.quantize(
        colors=PALETTE_COLOURS,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE,
    )


def _normalize(pose: Image.Image, scale: float, palette: Image.Image) -> Image.Image:
    size = (max(1, round(pose.width * scale)), max(1, round(pose.height * scale)))
    fitted = pose.resize(size, Image.Resampling.LANCZOS)
    fitted = ImageEnhance.Color(fitted).enhance(1.02)
    fitted = ImageEnhance.Contrast(fitted).enhance(1.04)
    fitted = ImageEnhance.Sharpness(fitted).enhance(1.25)
    alpha = fitted.getchannel("A").point(lambda value: 255 if value >= 96 else 0)
    colour = fitted.convert("RGB").quantize(palette=palette, dither=Image.Dither.NONE).convert("RGBA")
    colour.putalpha(alpha)
    bounds = alpha.getbbox()
    if bounds is None:
        raise ValueError("normalized pose became fully transparent")
    return colour.crop(bounds)


def _place(sheet: Image.Image, pose: Image.Image, column: int) -> None:
    x = column * CELL + (CELL - pose.width) // 2
    y = BASELINE - pose.height
    sheet.alpha_composite(pose, (x, y))


def _save_preview(sheet: Image.Image, path: Path) -> None:
    checker = Image.new("RGB", sheet.size, (37, 31, 52))
    pixels = checker.load()
    for y in range(sheet.height):
        for x in range(sheet.width):
            if ((x // 4) + (y // 4)) % 2:
                pixels[x, y] = (52, 43, 70)
    checker.paste(sheet, (0, 0), sheet)
    checker.resize((sheet.width * 8, sheet.height * 8), Image.Resampling.NEAREST).save(
        path, optimize=True
    )


def _build(name: str, target_height: int) -> None:
    source = SOURCE_ROOT / f"{name}_seated_concept_v02.png"
    extracted = SOURCE_ROOT / f"{name}_seated_extracted_v02.png"
    reference = RUNTIME_ROOT / f"{name}_sheet.png"
    output = RUNTIME_ROOT / f"{name}_seated_sheet.png"
    preview = SOURCE_ROOT / f"{name}_seated_sheet_native_preview.png"

    front_source, left_source, back_source = _extract_poses(source, extracted)
    scale = target_height / max(p.height for p in (front_source, left_source, back_source))
    palette = _palette(reference)
    front = _normalize(front_source, scale, palette)
    left = _normalize(left_source, scale, palette)
    right = left.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    back = _normalize(back_source, scale, palette)

    sheet = Image.new("RGBA", (COLS * CELL, CELL), (0, 0, 0, 0))
    for column, pose in enumerate((front, left, right, back)):
        _place(sheet, pose, column)
    sheet.save(output, optimize=True)
    _save_preview(sheet, preview)
    colours = len(sheet.getcolors(maxcolors=1_000_000) or [])
    print(f"saved {output.relative_to(PROJECT_ROOT)} {sheet.size} colours={colours}")


def main() -> None:
    for name, contract in CHARACTERS.items():
        _build(name, int(contract["target_height"]))


if __name__ == "__main__":
    main()
