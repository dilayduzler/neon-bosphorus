#!/usr/bin/env python3
"""Slice & chroma-key the gothic-cyberpunk lofi sprite sheets into crisp PNGs.

Does NOT touch any Godot code/scenes; writes clean review-ready PNG assets under
game/assets/sprites_v2/ so the user can approve every sprite before wiring physics.
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
from PIL import Image

OUT_DIR = Path(__file__).resolve().parents[2] / "game" / "assets" / "sprites_v2"


def is_green_key(r: int, g: int, b: int) -> bool:
    return g >= 140 and g > r + 42 and g > b + 42


def remove_green_screen(img: Image.Image) -> Image.Image:
    """Flood-fill remove #00FF00 background and despill green edge halos."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    visited = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    def try_seed(x: int, y: int) -> None:
        if 0 <= x < w and 0 <= y < h and not visited[y][x]:
            r, g, b, _a = px[x, y]
            if is_green_key(r, g, b) or (g > r + 26 and g > b + 26 and g >= 95):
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
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _a = px[nx, ny]
                if is_green_key(r, g, b) or (g > r + 26 and g > b + 26 and g >= 95):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Remove trapped bright-green holes (e.g. chair legs, hair gaps, plant leaves)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if g >= 165 and g > r + 52 and g > b + 52:
                px[x, y] = (0, 0, 0, 0)

    # Despill edge pixels bordering transparency
    updates: list[tuple[int, int, int, int, int]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            touches_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if nx < 0 or nx >= w or ny < 0 or ny >= h or px[nx, ny][3] == 0:
                    touches_bg = True
                    break
            if touches_bg and g > max(r, b) + 12:
                updates.append((x, y, r, int(max(r, b)), b))

    for x, y, r, g, b in updates:
        px[x, y] = (r, g, b, 255)

    return rgba


def fit_binary_alpha(cell: Image.Image, target_w: int, target_h: int, align_bottom: bool = True) -> Image.Image:
    bbox = cell.getbbox()
    if bbox is None:
        raise ValueError("Empty sprite cell after chroma keying!")
    cropped = cell.crop(bbox)
    cw, ch = cropped.size
    scale = min((target_w - 2) / cw, (target_h - 2) / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))

    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    rp = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rp[x, y]
            if a < 140:
                rp[x, y] = (0, 0, 0, 0)
            else:
                if g > max(r, b) + 22:
                    g = int(max(r, b))
                rp[x, y] = (r, g, b, 255)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    oy = (target_h - nh - 1) if align_bottom else (target_h - nh) // 2
    canvas.paste(resized, (ox, oy))
    return canvas


def slice_walk_sheet(src: Path, dst: Path) -> None:
    """Slice 4x4 walk cycle into a crisp uniform 4x4 sprite sheet (256x320, 64x80 per frame)."""
    with Image.open(src) as im:
        clean = remove_green_screen(im)
        w, h = clean.size
        cell_w, cell_h = w // 4, h // 4
        frame_w, frame_h = 64, 80
        sheet = Image.new("RGBA", (frame_w * 4, frame_h * 4), (0, 0, 0, 0))
        for row in range(4):
            for col in range(4):
                crop = clean.crop((col * cell_w, row * cell_h, (col + 1) * cell_w, (row + 1) * cell_h))
                frame = fit_binary_alpha(crop, frame_w, frame_h, align_bottom=True)
                sheet.paste(frame, (col * frame_w, row * frame_h))
        sheet.save(dst)
    print(f"Saved walk sheet: {dst} ({sheet.size[0]}x{sheet.size[1]}, 4x4 @ {frame_w}x{frame_h})")


def slice_outfits(src: Path, out_dir: Path) -> None:
    names = ["outfit_goth_punk.png", "outfit_crimson_lolita.png", "outfit_cyber_hoodie.png"]
    with Image.open(src) as im:
        clean = remove_green_screen(im)
        w, h = clean.size
        cell_w = w // 3
        for idx, name in enumerate(names):
            crop = clean.crop((idx * cell_w, 0, (idx + 1) * cell_w, h))
            sprite = fit_binary_alpha(crop, 64, 80, align_bottom=True)
            sprite.save(out_dir / name)
            print(f"Saved outfit: {out_dir / name} (64x80)")


def _find_object_boxes(rgba: Image.Image, min_pixels: int = 800) -> list[tuple[int, int, int, int]]:
    """Find bounding boxes of separated non-transparent sprites via BFS connected components."""
    w, h = rgba.size
    px = rgba.load()
    # Downsample mask 4x for super fast connected component detection
    scale = 4
    sw, sh = (w + scale - 1) // scale, (h + scale - 1) // scale
    occupied = [[False] * sw for _ in range(sh)]
    for y in range(h):
        sy = y // scale
        for x in range(w):
            if px[x, y][3] > 0:
                occupied[sy][x // scale] = True

    visited = [[False] * sw for _ in range(sh)]
    boxes: list[tuple[int, int, int, int]] = []
    for sy in range(sh):
        for sx in range(sw):
            if not occupied[sy][sx] or visited[sy][sx]:
                continue
            q: deque[tuple[int, int]] = deque([(sx, sy)])
            visited[sy][sx] = True
            min_x = max_x = sx
            min_y = max_y = sy
            count = 0
            while q:
                cx, cy = q.popleft()
                count += 1
                if cx < min_x:
                    min_x = cx
                if cx > max_x:
                    max_x = cx
                if cy < min_y:
                    min_y = cy
                if cy > max_y:
                    max_y = cy
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < sw and 0 <= ny < sh and occupied[ny][nx] and not visited[ny][nx]:
                        visited[ny][nx] = True
                        q.append((nx, ny))
            if count * scale * scale >= min_pixels:
                pad = 4
                boxes.append((
                    max(0, min_x * scale - pad),
                    max(0, min_y * scale - pad),
                    min(w, (max_x + 1) * scale + pad),
                    min(h, (max_y + 1) * scale + pad),
                ))
    # Sort into 3 rows by vertical center, then left-to-right within each row
    boxes.sort(key=lambda b: (b[1] + b[3]) / 2.0)
    rows: list[list[tuple[int, int, int, int]]] = []
    for box in boxes:
        cy = (box[1] + box[3]) / 2.0
        placed = False
        for row in rows:
            rcy = (row[0][1] + row[0][3]) / 2.0
            if abs(cy - rcy) < h * 0.16:
                row.append(box)
                placed = True
                break
        if not placed:
            rows.append([box])
    ordered: list[tuple[int, int, int, int]] = []
    for row in rows:
        row.sort(key=lambda b: (b[0] + b[2]) / 2.0)
        ordered.extend(row)
    return ordered


def slice_objects(src: Path, out_dir: Path) -> None:
    grid_spec = [
        ("obj_coding_desk.png", 128, 96),
        ("obj_desk_chair.png", 64, 80),
        ("obj_bed.png", 112, 112),
        ("obj_vinyl_cabinet.png", 80, 88),
        ("obj_bookshelf.png", 88, 120),
        ("obj_monstera_plant.png", 80, 96),
        ("obj_cat_mochi.png", 64, 48),
        ("obj_nightstand.png", 56, 72),
        ("obj_speaker.png", 56, 72),
    ]
    with Image.open(src) as im:
        clean = remove_green_screen(im)
        boxes = _find_object_boxes(clean)
        if len(boxes) != len(grid_spec):
            raise RuntimeError(f"Expected {len(grid_spec)} objects on sheet, detected {len(boxes)}: {boxes}")
        for (name, tw, th), box in zip(grid_spec, boxes):
            crop = clean.crop(box)
            sprite = fit_binary_alpha(crop, tw, th, align_bottom=True)
            sprite.save(out_dir / name)
            print(f"Saved object: {out_dir / name} ({tw}x{th}) from box {box}")


def slice_floor_and_rug(src: Path, out_dir: Path) -> None:
    with Image.open(src) as im:
        w, h = im.size
        mid = w // 2
        floor = im.crop((0, 0, mid, h)).convert("RGB").resize((256, 256), Image.Resampling.LANCZOS)
        floor.save(out_dir / "tile_dark_wood_floor.png")
        print(f"Saved floor swatch: {out_dir / 'tile_dark_wood_floor.png'} (256x256)")

        rug_raw = im.crop((mid, 0, w, h))
        rug_clean = remove_green_screen(rug_raw)
        rug = fit_binary_alpha(rug_clean, 192, 160, align_bottom=False)
        rug.save(out_dir / "obj_persian_rug.png")
        print(f"Saved rug: {out_dir / 'obj_persian_rug.png'} (192x160)")


def save_window_backdrop(src: Path, dst: Path) -> None:
    with Image.open(src) as im:
        win = im.convert("RGB").resize((640, 360), Image.Resampling.LANCZOS)
        quant = win.quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        quant.save(dst)
    print(f"Saved window backdrop: {dst} (640x360)")


def main() -> None:
    parser = argparse.ArgumentParser(description="Slice crisp gothic-cyberpunk lofi sprite sheets.")
    parser.add_argument("--walk", required=True, type=Path)
    parser.add_argument("--outfits", required=True, type=Path)
    parser.add_argument("--objects", required=True, type=Path)
    parser.add_argument("--floor-rug", required=True, type=Path)
    parser.add_argument("--window", required=True, type=Path)
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    slice_walk_sheet(args.walk, OUT_DIR / "heroine_walk_sheet.png")
    slice_outfits(args.outfits, OUT_DIR)
    slice_objects(args.objects, OUT_DIR)
    slice_floor_and_rug(args.floor_rug, OUT_DIR)
    save_window_backdrop(args.window, OUT_DIR / "room_window_backdrop.png")


if __name__ == "__main__":
    main()
