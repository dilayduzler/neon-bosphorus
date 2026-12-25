#!/usr/bin/env python3
"""Shrinks Neon Bosphorus v3 high-res wardrobe stickers to 32x44 pixel-art frames,
generates 4-direction x 4-row (idle + 3-step walk) 128x176 sprite sheets for both
bodies and every wardrobe layer, and outputs clean preview sheets for visual QA.

Layout of every generated sheet (128x176 RGBA, hframes=4, vframes=4):
  Columns (x): 0=down, 1=left, 2=right, 3=up
  Rows    (y): 0=idle, 1=walk_a (left step), 2=walk_b (pass), 3=walk_c (right step)

Body anatomy measured from body_female_neckless_slim.png & body_male_neckless_slim.png:
  - Head:      y=3..15  (x=10..21)
  - Eyes zone: y=9..12  (x=11..20)
  - Mouth:     y=13..14 (x=14..17)
  - Collar:    y=15..16 (x=13..18)
  - Torso:     y=17..28 (x=9..22, hands y=26..28)
  - Legs:      y=30..38 (x=12..19)
  - Feet:      y=38..40 (anchor 16, 41)
"""

from __future__ import annotations

import json
import os
from pathlib import Path
from typing import Tuple

from PIL import Image, ImageChops

REPO_ROOT = Path(__file__).resolve().parents[2]
SRC_DIR = REPO_ROOT / "tools" / "art_pipeline" / "source_v3" / "sprites"
OUT_DIR = REPO_ROOT / "game" / "assets" / "paper_doll" / "sprites"
PREVIEW_DIR = REPO_ROOT / "qa_output" / "paper_doll_v3"

FW, FH = 32, 44
COLS, ROWS = 4, 4  # 4 dirs x 4 anim rows -> 128x176
SHEET_W, SHEET_H = FW * COLS, FH * ROWS


def trim_alpha(img: Image.Image, threshold: int = 24) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= threshold else 0)
    bbox = alpha.getbbox()
    if bbox is None:
        return rgba
    return rgba.crop(bbox)


def crisp_resize(img: Image.Image, target_w: int, target_h: int, alpha_cutoff: int = 96) -> Image.Image:
    """Downscale high-res pixel art cleanly: Lanczos/Box sample for color stability,
    then snap alpha hard so edges stay crisp 1px pixel art without muddy halos."""
    src = trim_alpha(img)
    if src.width == 0 or src.height == 0:
        return Image.new("RGBA", (max(1, target_w), max(1, target_h)), (0, 0, 0, 0))
    # Use BOX for clean integer-like averaging, then sharpen alpha.
    resized = src.resize((max(1, target_w), max(1, target_h)), Image.Resampling.BOX)
    px = resized.load()
    for y in range(resized.height):
        for x in range(resized.width):
            r, g, b, a = px[x, y]
            if a < alpha_cutoff:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = (r, g, b, 255)
    return resized


def fit_in_box(img: Image.Image, box: Tuple[int, int, int, int], anchor_y: str = "center",
               alpha_cutoff: int = 96) -> Image.Image:
    """Fit trimmed image inside (x0, y0, x1, y1) preserving aspect ratio on a 32x44 canvas."""
    x0, y0, x1, y1 = box
    bw = x1 - x0 + 1
    bh = y1 - y0 + 1
    src = trim_alpha(img)
    scale = min(bw / max(1, src.width), bh / max(1, src.height))
    tw = max(1, int(round(src.width * scale)))
    th = max(1, int(round(src.height * scale)))
    small = crisp_resize(src, tw, th, alpha_cutoff=alpha_cutoff)

    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    dx = x0 + (bw - tw) // 2
    if anchor_y == "top":
        dy = y0
    elif anchor_y == "bottom":
        dy = y1 - th + 1
    else:
        dy = y0 + (bh - th) // 2
    canvas.paste(small, (dx, dy), small)
    return canvas


def to_grayscale_mask(frame: Image.Image) -> Image.Image:
    """Normalize eye iris mask to clean white/greyscale so runtime color modulation is vivid."""
    out = frame.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = int(round(0.299 * r + 0.587 * g + 0.114 * b))
            # Lift dark-ish iris values slightly while preserving lashes/outline near black
            if lum > 45:
                v = min(255, int(lum * 1.15))
                px[x, y] = (v, v, v, 255)
            else:
                px[x, y] = (r, g, b, 255)
    return out


def make_side_frame(front: Image.Image, facing_right: bool, x_squeeze: float = 0.80,
                    x_shift: int = 0) -> Image.Image:
    """Create a clean side-facing 32x44 frame by narrowing horizontally toward center."""
    src = front.copy()
    if not facing_right:
        src = src.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    nw = max(1, int(round(FW * x_squeeze)))
    narrowed = src.resize((nw, FH), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    ox = (FW - nw) // 2 + x_shift
    canvas.paste(narrowed, (ox, 0), narrowed)
    return canvas


def darken_for_back(frame: Image.Image, factor: float = 0.90) -> Image.Image:
    out = frame.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (int(r * factor), int(g * factor), int(b * factor), a)
    return out


def make_hair_back_fill(front: Image.Image) -> Image.Image:
    """Fill hair back view so it looks full & cohesive from behind (keeping subtle rim highlights)."""
    out = front.copy()
    px = out.load()
    # Copy outer edge dark/highlight silhouette into inner face cutout (y=8..16, x=11..20)
    # Sample dominant mid-dark hair tone from upper crown (y=4..8)
    samples = []
    for y in range(3, 9):
        for x in range(10, 22):
            r, g, b, a = px[x, y]
            if a > 0 and (r + g + b) > 35:
                samples.append((r, g, b))
    if not samples:
        return out
    samples.sort(key=lambda c: c[0] + c[1] + c[2])
    dark_tone = samples[len(samples) // 4]
    hi_tone = samples[min(len(samples) - 1, (len(samples) * 3) // 4)]
    for y in range(6, 17):
        for x in range(11, 21):
            if px[x, y][3] == 0:
                px[x, y] = (*hi_tone, 255) if y in (10, 11) and x in (13, 14, 17, 18) else (*dark_tone, 255)
    return out


def split_hair_layers(frame: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """Split a 32x44 hair frame into:
      - back: lower/side drapes (y >= 13) + side locks outside face
      - front: crown & bangs (y <= 11) + side locks framing cheeks
    """
    back = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    front = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = frame.load()
    bp = back.load()
    fp = front.load()
    for y in range(FH):
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            if y <= 10 or (y <= 16 and x in (9, 10, 11, 20, 21, 22)):
                fp[x, y] = c
            else:
                bp[x, y] = c
    return back, front


def apply_walk_pose(frame: Image.Image, row: int, direction: int,
                    leg_split_y: int = 33, bob_head: bool = True) -> Image.Image:
    """Apply crisp pixel-perfect walk cycle animation to a 32x44 frame:
      row 0: idle
      row 1: walk_a (left foot lifted/forward, body up 1px)
      row 2: walk_b (passing stance, neutral height)
      row 3: walk_c (right foot lifted/forward, body up 1px)
    """
    if row == 0:
        return frame.copy()

    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = frame.load()
    dp = out.load()

    body_dy = -1 if row in (1, 3) and bob_head else 0
    # Upper body / head / torso / clothes
    for y in range(min(leg_split_y, FH)):
        ny = y + body_dy
        if not (0 <= ny < FH):
            continue
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            nx = x
            # Subtle 1px shoulder/arm sway opposite stepping leg on front/back views
            if direction in (0, 3) and 22 <= y <= 28:
                if x <= 11 and row == 1:
                    ny_arm = ny - 1
                elif x >= 20 and row == 3:
                    ny_arm = ny - 1
                else:
                    ny_arm = ny
                if 0 <= ny_arm < FH:
                    dp[nx, ny_arm] = c
                continue
            dp[nx, ny] = c

    # Legs / boots below leg_split_y
    for y in range(leg_split_y, FH):
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            nx, ny = x, y
            if direction in (0, 3):  # down / up: alternate left (x<16) and right (x>=16)
                is_left = (x < 16)
                if row == 1:
                    ny = y - (2 if is_left else 0)
                elif row == 2:
                    ny = y - 1 if (y >= 38) else y
                elif row == 3:
                    ny = y - (0 if is_left else 2)
            else:  # side view (left=1, right=2): stride horizontally & lift front leg
                s_dir = 1 if direction == 2 else -1
                if row == 1:
                    nx = x + (s_dir if y >= 36 else 0)
                    ny = y - (1 if y >= 38 else 0)
                elif row == 2:
                    ny = y - (1 if y >= 39 else 0)
                elif row == 3:
                    nx = x - (s_dir if y >= 36 else 0)
                    ny = y - (1 if y >= 38 else 0)
            if 0 <= nx < FW and 0 <= ny < FH:
                dp[nx, ny] = c
    return out


def build_sheet(dir_frames: list[Image.Image], leg_split_y: int = 33,
                bob_head: bool = True) -> Image.Image:
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), (0, 0, 0, 0))
    for r in range(ROWS):
        for d in range(COLS):
            posed = apply_walk_pose(dir_frames[d], r, d, leg_split_y=leg_split_y, bob_head=bob_head)
            sheet.paste(posed, (d * FW, r * FH))
    return sheet


def make_4dir_from_front(front: Image.Image, mode: str = "generic") -> list[Image.Image]:
    if mode == "face":
        blank = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        left = make_side_frame(front, facing_right=False, x_squeeze=0.70, x_shift=-3)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.70, x_shift=3)
        return [front, left, right, blank]
    if mode == "hair":
        left = make_side_frame(front, facing_right=False, x_squeeze=0.92, x_shift=0)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.92, x_shift=0)
        back = make_hair_back_fill(front)
        return [front, left, right, back]
    left = make_side_frame(front, facing_right=False, x_squeeze=0.80, x_shift=0)
    right = make_side_frame(front, facing_right=True, x_squeeze=0.80, x_shift=0)
    back = darken_for_back(front, 0.90)
    return [front, left, right, back]


def process_bodies() -> None:
    out_sub = OUT_DIR / "bodies"
    out_sub.mkdir(parents=True, exist_ok=True)
    for name in ("body_female_neckless_slim.png", "body_male_neckless_slim.png"):
        src = Image.open(SRC_DIR / "bodies" / name).convert("RGBA")
        dir_frames = [src.crop((d * FW, 0, (d + 1) * FW, FH)) for d in range(4)]
        sheet = build_sheet(dir_frames, leg_split_y=33, bob_head=True)
        sheet.save(out_sub / name)
        print(f"  [body] {name} -> {sheet.size}")


def process_category(folder: str, box: Tuple[int, int, int, int], mode: str = "generic",
                     anchor_y: str = "center", leg_split_y: int = 33,
                     alpha_cutoff: int = 96) -> None:
    in_sub = SRC_DIR / folder
    out_sub = OUT_DIR / folder
    out_sub.mkdir(parents=True, exist_ok=True)

    # For hair we also create hair_back/ and hair_front/
    if folder == "hair":
        (OUT_DIR / "hair_back").mkdir(parents=True, exist_ok=True)
        (OUT_DIR / "hair_front").mkdir(parents=True, exist_ok=True)

    for fname in sorted(os.listdir(in_sub)):
        if not fname.endswith(".png"):
            continue
        raw = Image.open(in_sub / fname).convert("RGBA")
        front = fit_in_box(raw, box, anchor_y=anchor_y, alpha_cutoff=alpha_cutoff)

        # Keep eye iris masks bright & neutral for runtime color modulation
        if folder == "eyes" and fname.endswith("_tintmask.png"):
            front = to_grayscale_mask(front)

        dirs = make_4dir_from_front(front, mode=mode)
        sheet = build_sheet(dirs, leg_split_y=leg_split_y, bob_head=True)
        sheet.save(out_sub / fname)

        if folder == "hair":
            back_dirs = []
            front_dirs = []
            for d_idx, d_frame in enumerate(dirs):
                if d_idx == 3:
                    # Back view: put whole hair on back layer (renders at z=65 in UP view)
                    back_dirs.append(d_frame)
                    front_dirs.append(Image.new("RGBA", (FW, FH), (0, 0, 0, 0)))
                else:
                    b_part, f_part = split_hair_layers(d_frame)
                    back_dirs.append(b_part)
                    front_dirs.append(f_part)
            build_sheet(back_dirs, leg_split_y=leg_split_y).save(OUT_DIR / "hair_back" / fname)
            build_sheet(front_dirs, leg_split_y=leg_split_y).save(OUT_DIR / "hair_front" / fname)

        print(f"  [{folder}] {fname} -> {sheet.size}")


def build_qa_previews() -> None:
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

    def compose_outfit(label: str, layers: list[tuple[str, str, tuple[int, int, int] | None]]) -> Image.Image:
        # Render direction-aware z-order (hair_back shifts behind -> above body/top on UP col 3!)
        comp = Image.new("RGBA", (SHEET_W, SHEET_H), (22, 24, 42, 255))
        loaded = []
        for slot, rel_path, tint in layers:
            p = OUT_DIR / rel_path
            if not p.exists():
                continue
            im = Image.open(p).convert("RGBA")
            if tint is not None:
                tinted = im.copy()
                px = tinted.load()
                for y in range(tinted.height):
                    for x in range(tinted.width):
                        r, g, b, a = px[x, y]
                        if a > 0:
                            px[x, y] = (r * tint[0] // 255, g * tint[1] // 255, b * tint[2] // 255, a)
                im = tinted
            loaded.append((slot, im))

        z_normal = {"hair_back": 10, "body": 20, "eyes": 21, "mouth": 23, "footwear": 30,
                    "bottom": 40, "top": 50, "gloves": 55, "acc": 60, "hair_front": 70, "headwear": 80}
        for d in range(4):
            is_back = (d == 3)
            ordered = sorted(
                loaded,
                key=lambda item: (65 if (is_back and item[0] == "hair_back") else z_normal.get(item[0], 50))
            )
            for slot, im in ordered:
                if is_back and slot in ("eyes", "mouth"):
                    continue
                strip = im.crop((d * FW, 0, (d + 1) * FW, SHEET_H))
                comp.alpha_composite(strip, (d * FW, 0))

        out = comp.resize((SHEET_W * 4, SHEET_H * 4), Image.Resampling.NEAREST)
        out.save(PREVIEW_DIR / f"qa_{label}.png")
        print(f"  [preview] qa_{label}.png -> {out.size}")
        return out

    compose_outfit("female_vkei_walk", [
        ("hair_back", "hair_back/hair_streaked_braids.png", None),
        ("body", "bodies/body_female_neckless_slim.png", None),
        ("eyes", "eyes/eyes_preset_magenta.png", None),
        ("mouth", "mouths/mouth_neutral.png", None),
        ("footwear", "footwear/shoes_platform_combat.png", None),
        ("bottom", "bottoms/bottom_red_tartan_skirt.png", None),
        ("top", "tops/top_fur_punk_jacket.png", None),
        ("acc", "accessories/acc_starter_camera.png", None),
        ("hair_front", "hair_front/hair_streaked_braids.png", None),
        ("headwear", "headwear/hat_leather_newsboy.png", None),
    ])

    compose_outfit("male_vkei_walk", [
        ("hair_back", "hair_back/hair_vkei_spiky_emo.png", None),
        ("body", "bodies/body_male_neckless_slim.png", None),
        ("eyes", "eyes/eyes_preset_cyan.png", None),
        ("mouth", "mouths/mouth_punk_smirk.png", None),
        ("footwear", "footwear/shoes_platform_combat.png", None),
        ("bottom", "bottoms/bottom_ripped_chain_jeans.png", None),
        ("top", "tops/top_fur_punk_jacket.png", None),
        ("hair_front", "hair_front/hair_vkei_spiky_emo.png", None),
    ])

    compose_outfit("female_goth_lolita_walk", [
        ("hair_back", "hair_back/hair_hime_cut.png", None),
        ("body", "bodies/body_female_neckless_slim.png", None),
        ("eyes", "eyes/eyes_round_anime_tintmask.png", (217, 30, 54)),
        ("mouth", "mouths/mouth_cat_w.png", None),
        ("footwear", "footwear/shoes_tall_buckled_boots.png", None),
        ("bottom", "bottoms/bottom_black_tiered_skirt.png", None),
        ("top", "tops/top_goth_lace_blouse.png", None),
        ("gloves", "gloves/gloves_fingerless_studded.png", None),
        ("hair_front", "hair_front/hair_hime_cut.png", None),
        ("headwear", "headwear/hat_goth_headdress.png", None),
    ])


def main() -> None:
    print("Processing Neon Bosphorus v3 Paper-Doll sprites -> 128x176 (4 dirs x 4 walk rows)...")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    process_bodies()

    # Boxes tuned directly to the measured body_female/male_neckless_slim 32x44 pixels:
    process_category("eyes",        (11,  9, 20, 12), mode="face",    anchor_y="center", alpha_cutoff=70, leg_split_y=44)
    process_category("mouths",      (14, 13, 17, 13), mode="face",    anchor_y="center", alpha_cutoff=50, leg_split_y=44)
    process_category("footwear",    (11, 34, 20, 41), mode="generic", anchor_y="bottom", leg_split_y=34)
    process_category("bottoms",     ( 9, 26, 22, 38), mode="generic", anchor_y="top",    leg_split_y=35)
    process_category("tops",        ( 8, 16, 23, 29), mode="generic", anchor_y="top",    leg_split_y=44)
    process_category("gloves",      ( 8, 24, 23, 29), mode="generic", anchor_y="bottom", leg_split_y=44)
    process_category("accessories", (10, 17, 22, 29), mode="generic", anchor_y="top",    leg_split_y=44)
    process_category("hair",        ( 6,  0, 25, 25), mode="hair",    anchor_y="top",    leg_split_y=44)
    process_category("headwear",    ( 8,  0, 23,  9), mode="generic", anchor_y="top",    leg_split_y=44)

    print("Generating QA preview sheets...")
    build_qa_previews()
    print("Done!")


if __name__ == "__main__":
    main()
