#!/usr/bin/env python3
"""Process high-detail AI pixel art assets for Neon Bosphorus Lofi Apartment.

Outputs (all multiples of 8px, crisp binary alpha on sprites, zero green fringes):
- game/assets/textures/lofi_apartment_bg.png  (640x360, RGB)
- game/assets/textures/hero.png               (48x64, RGBA)
- game/assets/textures/portrait_hero.png      (96x96, RGB/RGBA)
- game/assets/textures/lofi_cat.png           (32x32, RGBA)
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parents[2] / "game" / "assets" / "textures"


def is_green_key(r: int, g: int, b: int) -> bool:
    """Detect neon #00FF00 chroma-key pixels (handles JPEG compression artifacts)."""
    return g >= 145 and g > r + 45 and g > b + 45


def flood_fill_remove_green(img: Image.Image) -> Image.Image:
    """Border flood-fill green-screen removal + despill, returning crisp binary-alpha RGBA."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    pixels = rgba.load()

    visited = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    def try_seed(x: int, y: int) -> None:
        if 0 <= x < w and 0 <= y < h and not visited[y][x]:
            r, g, b, _a = pixels[x, y]
            if is_green_key(r, g, b) or (g > r + 25 and g > b + 25 and g >= 95):
                visited[y][x] = True
                q.append((x, y))

    for x in range(w):
        try_seed(x, 0)
        try_seed(x, h - 1)
    for y in range(h):
        try_seed(0, y)
        try_seed(w - 1, y)

    while q:
        cx, cy = q.popleft()
        pixels[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _a = pixels[nx, ny]
                # Slightly looser inside flood-fill to catch soft JPEG fringe around outline
                if is_green_key(r, g, b) or (g > r + 28 and g > b + 28 and g >= 95):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Also remove isolated bright green trapped holes (e.g. between arm & torso or legs)
    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            if g >= 175 and g > r + 60 and g > b + 60:
                pixels[x, y] = (0, 0, 0, 0)

    # Despill remaining edge pixels that sit next to transparency
    despill_coords: list[tuple[int, int, int, int, int]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            touches_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if nx < 0 or nx >= w or ny < 0 or ny >= h or pixels[nx, ny][3] == 0:
                    touches_bg = True
                    break
            if touches_bg and g > max(r, b) + 10:
                # Clamp green down cleanly so no green halo remains
                new_g = min(g, int(max(r, b) * 0.95))
                despill_coords.append((x, y, r, new_g, b))

    for x, y, r, g, b in despill_coords:
        pixels[x, y] = (r, g, b, 255)

    return rgba


def crop_and_fit_sprite(rgba: Image.Image, target_w: int, target_h: int, bottom_pad: int = 1) -> Image.Image:
    """Tight-crop non-transparent subject, scale cleanly, align feet to bottom, enforce binary alpha."""
    bbox = rgba.getbbox()
    if bbox is None:
        raise ValueError("Sprite became completely transparent after chroma keying!")
    cropped = rgba.crop(bbox)
    cw, ch = cropped.size

    avail_w = target_w - 2
    avail_h = target_h - bottom_pad - 2
    scale = min(avail_w / cw, avail_h / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))

    # Premultiplied-style crisp downscale then hard binary alpha threshold
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    rp = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rp[x, y]
            if a < 140:
                rp[x, y] = (0, 0, 0, 0)
            else:
                # Remove any faint green spill on newly resampled edge pixels
                if g > max(r, b) + 18:
                    g = int(max(r, b))
                rp[x, y] = (r, g, b, 255)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    px = (target_w - nw) // 2
    py = target_h - bottom_pad - nh
    canvas.paste(resized, (px, py))
    return canvas


def process_background(src: Path, dst: Path) -> None:
    """Resize apartment art to 640x360 with crisp pixel-art palette quantization."""
    with Image.open(src) as im:
        rgb = im.convert("RGB").resize((640, 360), Image.Resampling.LANCZOS)
        # Subtle quantization keeps it crisp pixel-art without muddy banding
        quant = rgb.quantize(colors=160, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        quant.save(dst)
    print(f"Saved background: {dst} ({quant.size[0]}x{quant.size[1]})")


def process_portrait(src: Path, dst: Path) -> None:
    """Resize portrait to 96x96 crisp pixel art with 1px cyan neon frame."""
    with Image.open(src) as im:
        rgb = im.convert("RGB").resize((96, 96), Image.Resampling.LANCZOS)
        quant = rgb.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
        draw = ImageDraw.Draw(quant)
        draw.rectangle([0, 0, 95, 95], outline=(72, 245, 255, 255), width=1)
        quant.save(dst)
    print(f"Saved portrait: {dst} ({quant.size[0]}x{quant.size[1]})")


def process_sprite(src: Path, dst: Path, width: int, height: int) -> None:
    with Image.open(src) as im:
        keyed = flood_fill_remove_green(im)
        final = crop_and_fit_sprite(keyed, width, height, bottom_pad=1)
        final.save(dst)
    print(f"Saved sprite: {dst} ({final.size[0]}x{final.size[1]})")


def main() -> None:
    parser = argparse.ArgumentParser(description="Process high-detail cyberpunk lofi pixel art assets.")
    parser.add_argument("--bg", required=True, type=Path)
    parser.add_argument("--hero", required=True, type=Path)
    parser.add_argument("--portrait", required=True, type=Path)
    parser.add_argument("--cat", required=True, type=Path)
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    process_background(args.bg, OUT_DIR / "lofi_apartment_bg.png")
    process_sprite(args.hero, OUT_DIR / "hero.png", 64, 88)
    process_portrait(args.portrait, OUT_DIR / "portrait_hero.png")
    process_sprite(args.cat, OUT_DIR / "lofi_cat.png", 48, 48)


if __name__ == "__main__":
    main()
