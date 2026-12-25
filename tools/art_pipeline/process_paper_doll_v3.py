#!/usr/bin/env python3
"""Upgrades Neon Bosphorus v3 Paper-Doll sprites to CRISP 64x88 HD pixel frames
(256x352 4x4 sheets: 4 dirs x 4 rows [idle, walk_a, walk_b, walk_c]).

Why 64x88 instead of 32x44?
  At 32x44, high-detail stickers (braids, fur collar, tartan plaid, necklace,
  crossbody camera strap, eye sclera/sparkle) crush into blurry blobs.
  At 64x88 (exact 2x the body grid), every detail stays razor sharp!
  Render in Godot at scale=0.75 (48x66 on-screen in 640x360 apartment).

True 2-layer eyes:
  - eyes_base/<id>.png  : dark lashes + white sclera + white specular shine (NOT tinted)
  - eyes_iris/<id>.png  : mid-grey iris pixels only (tinted at runtime by eye_color hex!)
"""

from __future__ import annotations

import os
from pathlib import Path
from typing import Tuple

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
SRC_DIR = REPO_ROOT / "tools" / "art_pipeline" / "source_v3" / "sprites"
OUT_DIR = REPO_ROOT / "game" / "assets" / "paper_doll" / "sprites"
PREVIEW_DIR = REPO_ROOT / "qa_output" / "paper_doll_v3"

FW, FH = 64, 88          # 2x the 32x44 template for crisp high-detail pixel art!
COLS, ROWS = 4, 4        # 4 dirs x 4 anim rows -> 256x352
SHEET_W, SHEET_H = FW * COLS, FH * ROWS


def trim_alpha(img: Image.Image, threshold: int = 24) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= threshold else 0)
    bbox = alpha.getbbox()
    if bbox is None:
        return rgba
    return rgba.crop(bbox)


def crisp_resize(img: Image.Image, target_w: int, target_h: int, alpha_cutoff: int = 96) -> Image.Image:
    src = trim_alpha(img)
    if src.width == 0 or src.height == 0:
        return Image.new("RGBA", (max(1, target_w), max(1, target_h)), (0, 0, 0, 0))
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


def split_tintmask_eye(frame: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """Split a greyscale eye frame into:
      - base: dark lashes (lum < 58) + white sclera/shine (lum > 212) -> UN-TINTED
      - iris: mid-grey iris pixels (58 <= lum <= 212) lifted slightly -> TINTED
    """
    base = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    iris = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = frame.load()
    bp = base.load()
    ip = iris.load()
    for y in range(FH):
        for x in range(FW):
            r, g, b, a = sp[x, y]
            if a == 0:
                continue
            lum = int(round(0.299 * r + 0.587 * g + 0.114 * b))
            if lum < 58 or lum > 212:
                bp[x, y] = (r, g, b, 255)
            else:
                v = min(255, int(lum * 1.45))
                ip[x, y] = (v, v, v, 255)
    return base, iris


def make_side_frame(front: Image.Image, facing_right: bool, x_squeeze: float = 0.80,
                    x_shift: int = 0) -> Image.Image:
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
    for y in range(FH):
        for x in range(FW):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (int(r * factor), int(g * factor), int(b * factor), a)
    return out


def make_hair_back_fill(front: Image.Image) -> Image.Image:
    out = front.copy()
    px = out.load()
    samples = []
    for y in range(6, 18):
        for x in range(20, 44):
            r, g, b, a = px[x, y]
            if a > 0 and (r + g + b) > 35:
                samples.append((r, g, b))
    if not samples:
        return out
    samples.sort(key=lambda c: c[0] + c[1] + c[2])
    dark_tone = samples[len(samples) // 4]
    hi_tone = samples[min(len(samples) - 1, (len(samples) * 3) // 4)]
    for y in range(12, 34):
        for x in range(22, 42):
            if px[x, y][3] == 0:
                px[x, y] = (*hi_tone, 255) if y in (20, 21, 22) and (26 <= x <= 29 or 34 <= x <= 37) else (*dark_tone, 255)
    return out


def split_hair_layers(frame: Image.Image) -> Tuple[Image.Image, Image.Image]:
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
            if y <= 20 or (y <= 34 and (x <= 23 or x >= 40)):
                fp[x, y] = c
            else:
                bp[x, y] = c
    return back, front


def apply_walk_pose(frame: Image.Image, row: int, direction: int,
                    leg_split_y: int = 70, bob_head: bool = True) -> Image.Image:
    if row == 0:
        return frame.copy()

    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = frame.load()
    dp = out.load()

    body_dy = -2 if row in (1, 3) and bob_head else 0
    for y in range(min(leg_split_y, FH)):
        ny = y + body_dy
        if not (0 <= ny < FH):
            continue
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            if direction in (0, 3) and 44 <= y <= 56:
                if x <= 23 and row == 1:
                    ny_arm = ny - 1
                elif x >= 40 and row == 3:
                    ny_arm = ny - 1
                else:
                    ny_arm = ny
                if 0 <= ny_arm < FH:
                    dp[x, ny_arm] = c
                continue
            dp[x, ny] = c

    for y in range(leg_split_y, FH):
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            nx, ny = x, y
            if direction in (0, 3):
                is_left = (x < 32)
                if row == 1:
                    ny = y - (4 if is_left else 0)
                elif row == 2:
                    ny = y - 1 if y >= 76 else y
                elif row == 3:
                    ny = y - (0 if is_left else 4)
            else:
                s_dir = 2 if direction == 2 else -2
                if row == 1:
                    nx = x + (s_dir if y >= 72 else 0)
                    ny = y - (2 if y >= 76 else 0)
                elif row == 2:
                    ny = y - (1 if y >= 78 else 0)
                elif row == 3:
                    nx = x - (s_dir if y >= 72 else 0)
                    ny = y - (2 if y >= 76 else 0)
            if 0 <= nx < FW and 0 <= ny < FH:
                dp[nx, ny] = c
    return out


def build_sheet(dir_frames: list[Image.Image], leg_split_y: int = 70,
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
        left = make_side_frame(front, facing_right=False, x_squeeze=0.72, x_shift=-5)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.72, x_shift=5)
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
        # Crisp 2x NEAREST upscale of the 32x44 base body -> 64x88
        dir_frames = [
            src.crop((d * 32, 0, (d + 1) * 32, 44)).resize((FW, FH), Image.Resampling.NEAREST)
            for d in range(4)
        ]
        sheet = build_sheet(dir_frames, leg_split_y=68, bob_head=True)
        sheet.save(out_sub / name)
        print(f"  [body] {name} -> {sheet.size}")


def process_eyes() -> None:
    in_sub = SRC_DIR / "eyes"
    out_sub = OUT_DIR / "eyes"
    out_base = OUT_DIR / "eyes_base"
    out_iris = OUT_DIR / "eyes_iris"
    out_sub.mkdir(parents=True, exist_ok=True)
    out_base.mkdir(parents=True, exist_ok=True)
    out_iris.mkdir(parents=True, exist_ok=True)

    eye_box = (21, 18, 42, 24)
    for fname in sorted(os.listdir(in_sub)):
        if not fname.endswith(".png"):
            continue
        raw = Image.open(in_sub / fname).convert("RGBA")
        front = fit_in_box(raw, eye_box, anchor_y="center", alpha_cutoff=70)
        dirs = make_4dir_from_front(front, mode="face")
        build_sheet(dirs, leg_split_y=88).save(out_sub / fname)

        if fname.endswith("_tintmask.png"):
            base_dirs, iris_dirs = [], []
            for df in dirs:
                b, ir = split_tintmask_eye(df)
                base_dirs.append(b)
                iris_dirs.append(ir)
            build_sheet(base_dirs, leg_split_y=88).save(out_base / fname)
            build_sheet(iris_dirs, leg_split_y=88).save(out_iris / fname)
        print(f"  [eyes] {fname} -> ({SHEET_W}, {SHEET_H})")


def process_category(folder: str, box: Tuple[int, int, int, int], mode: str = "generic",
                     anchor_y: str = "center", leg_split_y: int = 70,
                     alpha_cutoff: int = 96) -> None:
    in_sub = SRC_DIR / folder
    out_sub = OUT_DIR / folder
    out_sub.mkdir(parents=True, exist_ok=True)
    if folder == "hair":
        (OUT_DIR / "hair_back").mkdir(parents=True, exist_ok=True)
        (OUT_DIR / "hair_front").mkdir(parents=True, exist_ok=True)

    for fname in sorted(os.listdir(in_sub)):
        if not fname.endswith(".png"):
            continue
        raw = Image.open(in_sub / fname).convert("RGBA")
        front = fit_in_box(raw, box, anchor_y=anchor_y, alpha_cutoff=alpha_cutoff)
        dirs = make_4dir_from_front(front, mode=mode)
        sheet = build_sheet(dirs, leg_split_y=leg_split_y, bob_head=True)
        sheet.save(out_sub / fname)

        if folder == "hair":
            back_dirs, front_dirs = [], []
            for d_idx, d_frame in enumerate(dirs):
                if d_idx == 3:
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

    def compose_outfit(label: str, layers: list[tuple[str, str, tuple[int, int, int] | None]]) -> None:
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

        z_normal = {"hair_back": 10, "body": 20, "eyes_base": 21, "eyes_iris": 22, "mouth": 23,
                    "footwear": 30, "bottom": 40, "top": 50, "gloves": 55, "acc": 60,
                    "hair_front": 70, "headwear": 80}
        for d in range(4):
            is_back = (d == 3)
            ordered = sorted(
                loaded,
                key=lambda item: (65 if (is_back and item[0] == "hair_back") else z_normal.get(item[0], 50))
            )
            for slot, im in ordered:
                if is_back and slot in ("eyes_base", "eyes_iris", "mouth"):
                    continue
                strip = im.crop((d * FW, 0, (d + 1) * FW, SHEET_H))
                comp.alpha_composite(strip, (d * FW, 0))

        # Save 2x preview of the full 4x4 sheet AND a giant crisp front-idle close-up
        comp.resize((SHEET_W * 2, SHEET_H * 2), Image.Resampling.NEAREST).save(PREVIEW_DIR / f"qa_{label}.png")
        closeup = comp.crop((0, 0, FW, FH)).resize((FW * 5, FH * 5), Image.Resampling.NEAREST)
        closeup.save(PREVIEW_DIR / f"closeup_{label}.png")
        print(f"  [preview] closeup_{label}.png -> {closeup.size}")

    compose_outfit("female_vkei", [
        ("hair_back", "hair_back/hair_streaked_braids.png", None),
        ("body", "bodies/body_female_neckless_slim.png", None),
        ("eyes_base", "eyes_base/eyes_round_anime_tintmask.png", None),
        ("eyes_iris", "eyes_iris/eyes_round_anime_tintmask.png", (255, 30, 142)),
        ("mouth", "mouths/mouth_neutral.png", None),
        ("footwear", "footwear/shoes_platform_combat.png", None),
        ("bottom", "bottoms/bottom_red_tartan_skirt.png", None),
        ("top", "tops/top_fur_punk_jacket.png", None),
        ("acc", "accessories/acc_starter_camera.png", None),
        ("hair_front", "hair_front/hair_streaked_braids.png", None),
        ("headwear", "headwear/hat_leather_newsboy.png", None),
    ])


def main() -> None:
    print("Processing Neon Bosphorus v3 Paper-Doll sprites -> CRISP 256x352 (64x88 x 4x4)...")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    process_bodies()
    process_eyes()

    # Coordinates doubled precisely for 64x88 crisp pixel canvas!
    process_category("mouths",      (30, 26, 33, 27), mode="face",    anchor_y="center", alpha_cutoff=60, leg_split_y=88)
    process_category("footwear",    (22, 68, 41, 82), mode="generic", anchor_y="bottom", leg_split_y=68)
    process_category("bottoms",     (17, 50, 46, 76), mode="generic", anchor_y="top",    leg_split_y=88)
    process_category("tops",        (16, 32, 47, 58), mode="generic", anchor_y="top",    leg_split_y=88)
    process_category("gloves",      (16, 48, 47, 58), mode="generic", anchor_y="bottom", leg_split_y=88)
    process_category("accessories", (31, 47, 45, 59), mode="generic", anchor_y="center", leg_split_y=88)
    process_category("hair",        (11,  1, 52, 52), mode="hair",    anchor_y="top",    leg_split_y=88)
    process_category("headwear",    (15,  0, 48, 17), mode="generic", anchor_y="top",    leg_split_y=88)

    build_qa_previews()
    print("Done!")


if __name__ == "__main__":
    main()
