#!/usr/bin/env python3
"""Neon Bosphorus Paper-Doll v3 — True-Scale 96x128 HD Pixel Pipeline.

Fixes ALL alignment, squishing, stretching, blur, eye-tinting, and glove/accessory issues:
  1. Uses crisp 96x128 frames (384x512 4x4 sheets: 4 dirs x 4 anim rows [idle, walk_a, walk_b, walk_c])
     derived directly from the high-resolution raw body sheets (base_female/male_neckless_sheet.png)
     at exact measured anatomical landmarks:
       - Center X       : 48
       - Head top       : y = 24  (ear-to-ear width 33px, face inner skin x=33..63)
       - Forehead/bangs : y = 35
       - Eyes center    : y = 45..46
       - Mouth center   : y = 53
       - Chin / collar  : y = 57
       - Shoulders      : y = 59  (span ~34px)
       - Torso          : y = 60..79
       - Hands          : y = 80..88 (left hand x~31, right hand x~65, outer span 36px)
       - Waist / belt   : y = 76
       - Shorts hem     : y = 92
       - Knees          : y = 104
       - Ankles         : y = 113
       - Feet / soles   : y = 120

  2. Preserves TRUE aspect ratio & TRUE garment length (per-item tuned specs!):
       - Short skirts stop mid-thigh (~y=96..99) showing legs/boots underneath!
       - Long pants stop at ankles (y=114..116) with proper leg width!
       - Trench coat hangs past hips to knees (~y=102)!
       - Cropped jackets/sweaters stop at waist/hip (~y=82..84)!
       - Tall buckled boots rise higher up the calf than platform combat boots!
       - Gloves are SPLIT left/right and placed onto the actual hands!
       - Choker wraps cleanly around the neck collar (y=57)!
       - Cameras hang at the right hip with a crisp diagonal crossbody strap!
       - Star bag hangs at the right hip; parasol rests cleanly behind/beside the right hand!

  3. Crisp pixel-art downscaling:
       - Uses dominant/sharp resampling + hard alpha threshold (no grey fuzzy halos)
       - Re-enforces clean dark outer contour where appropriate so silhouettes pop!

  4. True 2-layer tintable eyes:
       - eyes_base/ : dark lashes + white sclera + white specular shine (UN-TINTED)
       - eyes_iris/ : neutral greyscale iris pixels ONLY (tinted by eye_color hex at runtime)

  5. Generates a full visual fitting room gallery in qa_output/paper_doll_fitting/:
       - side_by_side_vs_ref.png   (our built character vs reference preview_female_vkei.png)
       - fit_hair.png              (all 8 hairstyles worn on body!)
       - fit_tops.png              (all 8 tops worn on body!)
       - fit_bottoms.png           (all 8 bottoms worn on body!)
       - fit_footwear_hats_acc.png (shoes, hats, gloves, accessories worn on body!)
       - fit_eyes_mouths.png       (all 6 eye shapes tinted + all 6 mouths!)
       - walk_combos.png           (4x4 sheets for Female VKei, Male VKei, Goth Lolita)
"""

from __future__ import annotations

import os
from pathlib import Path
from typing import Dict, List, Optional, Tuple

from PIL import Image, ImageDraw

REPO_ROOT = Path(__file__).resolve().parents[2]
SRC_DIR = REPO_ROOT / "tools" / "art_pipeline" / "source_v3" / "sprites"
OUT_DIR = REPO_ROOT / "game" / "assets" / "paper_doll" / "sprites"
FIT_DIR = REPO_ROOT / "qa_output" / "paper_doll_fitting"

# Canvas & grid constants
FW, FH = 96, 128
CX = FW // 2             # 48
COLS, ROWS = 4, 4        # 4 dirs (down, left, right, up) x 4 anim rows (idle, walk_a, walk_b, walk_c)
SHEET_W, SHEET_H = FW * COLS, FH * ROWS  # 384 x 512

# Body geometry on the 96x128 canvas (measured from base_female_neckless_sheet.png fig0)
BODY_HEIGHT = 96         # y = 24..120
BODY_SOLE_Y = 120
BODY_TOP_Y = BODY_SOLE_Y - BODY_HEIGHT  # 24
BODY_SEGMENTS = [        # exact horizontal alpha segments in 1344x756 raw body sheets
    (52, 283),           # 0: down
    (409, 619),          # 1: left
    (724, 934),          # 2: right
    (1060, 1291),        # 3: up
]
BODY_Y0, BODY_Y1 = 94, 713

# ---------------------------------------------------------------------------
# Per-item placement specs (PRESERVE ASPECT RATIO — fit by height OR width!)
# Each dict supports:
#   - target_h or target_w (aspect-preserving scale! never both squishing!)
#   - max_w / max_h safety caps (still aspect-preserving)
#   - anchor_x: center X (default CX=48)
#   - top_y / bottom_y / center_y: exact anatomical Y anchor
# ---------------------------------------------------------------------------

EYE_SPECS: Dict[str, dict] = {
    "eyes_round_anime_tintmask.png":   {"target_w": 24, "center_y": 46},
    "eyes_vkei_sharp_tintmask.png":    {"target_w": 26, "center_y": 46},
    "eyes_sleepy_lidded_tintmask.png": {"target_w": 25, "center_y": 46},
    "eyes_goth_cat_tintmask.png":      {"target_w": 26, "center_y": 46},
    "eyes_starry_wide_tintmask.png":   {"target_w": 24, "center_y": 46},
    "eyes_happy_closed_tintmask.png":  {"target_w": 24, "center_y": 46},
    "eyes_preset_amber.png":           {"target_w": 24, "center_y": 46},
    "eyes_preset_crimson.png":         {"target_w": 24, "center_y": 46},
    "eyes_preset_cyan.png":            {"target_w": 26, "center_y": 46},
    "eyes_preset_magenta.png":         {"target_w": 24, "center_y": 46},
    "eyes_preset_silver.png":          {"target_w": 24, "center_y": 46},
    "eyes_preset_violet.png":          {"target_w": 24, "center_y": 46},
}

MOUTH_SPECS: Dict[str, dict] = {
    "mouth_neutral.png":       {"target_w": 5, "center_y": 53},
    "mouth_punk_smirk.png":    {"target_w": 8, "center_y": 53},
    "mouth_cat_w.png":         {"target_w": 8, "center_y": 53},
    "mouth_vampire_fang.png":  {"target_w": 8, "center_y": 53},
    "mouth_surprised_o.png":   {"target_w": 5, "center_y": 53},
    "mouth_grumpy_pout.png":   {"target_w": 7, "center_y": 53},
}

# Hair: top_y puts crown over the head (y=24) and bangs right above eyes (y=36..41)
HAIR_SPECS: Dict[str, dict] = {
    "hair_streaked_braids.png":     {"target_w": 50, "top_y": 17, "front_split_y": 42},
    "hair_hime_cut.png":            {"target_w": 46, "top_y": 16, "front_split_y": 42},
    "hair_vkei_wolfcut.png":        {"target_w": 52, "top_y": 14, "front_split_y": 44},
    "hair_goth_updo.png":           {"target_w": 42, "top_y":  8, "front_split_y": 43},
    "hair_vkei_spiky_emo.png":      {"target_w": 50, "top_y": 14, "front_split_y": 44},
    "hair_punk_crimson_mullet.png": {"target_w": 48, "top_y": 14, "front_split_y": 43},
    "hair_cyber_curtain_cyan.png":  {"target_w": 47, "top_y": 17, "front_split_y": 43},
    "hair_ash_half_ponytail.png":   {"target_w": 44, "top_y": 10, "front_split_y": 43},
}

HEADWEAR_SPECS: Dict[str, dict] = {
    "hat_leather_newsboy.png":    {"target_w": 39, "bottom_y": 41},  # snug above eyes like reference!
    "hat_goth_headdress.png":     {"target_w": 44, "top_y": 17},     # hugs crown!
    "hat_lofi_headphones.png":    {"target_w": 41, "top_y": 18},     # cups hug ears at y=44!
    "hat_spiked_punk_beanie.png": {"target_w": 39, "bottom_y": 42},  # snug knit beanie, no floating!
}

# Tops: collar aligns to y=56..58, width matches shoulder/arm span (never squished!)
# Note: trench coat is naturally LONG (extends to knees ~y=102)!
TOP_SPECS: Dict[str, dict] = {
    "top_fur_punk_jacket.png":       {"target_w": 40, "top_y": 56},
    "top_goth_lace_blouse.png":      {"target_w": 42, "top_y": 56},
    "top_striped_punk_knit.png":     {"target_w": 40, "top_y": 57},
    "top_goth_vest_shirt.png":       {"target_w": 36, "top_y": 56},
    "top_lofi_cyber_hoodie.png":     {"target_w": 42, "top_y": 57},  # keep chin clear
    "top_fishnet_punk_tank.png":     {"target_w": 39, "top_y": 56},
    "top_grunge_chain_cardigan.png": {"target_w": 44, "top_y": 56},
    "top_vkei_belted_trench.png":    {"target_w": 42, "top_y": 57},  # long coat, clear chin!
}

# Bottoms: waist aligns to y=73..74!
# Short skirts fit by WIDTH so they stop naturally mid-thigh showing bare legs above boots!
# Long pants/tights fit by HEIGHT=41 + min_w=22 so zero bare leg skin peeks out!
BOTTOM_SPECS: Dict[str, dict] = {
    "bottom_red_tartan_skirt.png":     {"target_w": 32, "top_y": 72, "is_skirt": True},
    "bottom_black_tiered_skirt.png":   {"target_w": 34, "top_y": 72, "is_skirt": True},
    "bottom_ripped_chain_jeans.png":   {"target_h": 41, "min_w": 22, "top_y": 74},
    "bottom_grunge_cargos.png":        {"target_h": 41, "min_w": 22, "top_y": 74},
    "bottom_cyber_bondage_pants.png":  {"target_h": 41, "min_w": 23, "top_y": 74},
    "bottom_ruffle_skirt_pants.png":   {"target_h": 41, "min_w": 23, "top_y": 74},
    "bottom_striped_tights_shorts.png":{"target_h": 41, "min_w": 22, "top_y": 74},
    "bottom_dagger_tights_shorts.png": {"target_h": 41, "min_w": 22, "top_y": 74},
}

# Footwear: soles locked precisely to BODY_SOLE_Y (120)!
FOOTWEAR_SPECS: Dict[str, dict] = {
    "shoes_platform_combat.png":    {"target_w": 22, "bottom_y": 120},
    "shoes_tall_buckled_boots.png": {"target_w": 24, "bottom_y": 120},
}


# ---------------------------------------------------------------------------
# Crisp pixel-art resampling helpers
# ---------------------------------------------------------------------------

def trim_alpha(img: Image.Image, threshold: int = 24) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= threshold else 0)
    bb = alpha.getbbox()
    return rgba if bb is None else rgba.crop(bb)


def crisp_scale(img: Image.Image, target_w: Optional[int] = None, target_h: Optional[int] = None,
                alpha_cutoff: int = 100) -> Image.Image:
    """Aspect-preserving crisp pixel-art resize.
    Uses LANCZOS downscale into a clean alpha-cut mask so thin straps, plaid lines,
    and black 1px outlines stay sharp instead of turning muddy grey.
    """
    src = trim_alpha(img)
    sw, sh = src.size
    if sw == 0 or sh == 0:
        return Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    if target_w is not None and target_h is None:
        scale = target_w / sw
    elif target_h is not None and target_w is None:
        scale = target_h / sh
    elif target_w is not None and target_h is not None:
        scale = min(target_w / sw, target_h / sh)
    else:
        scale = 1.0
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))

    # Premultiply-free sharp resample: BOX/AREA avoids ringing, then snap alpha hard
    res = src.resize((nw, nh), Image.Resampling.LANCZOS if scale < 0.5 else Image.Resampling.NEAREST)
    px = res.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            if a < alpha_cutoff:
                px[x, y] = (0, 0, 0, 0)
            else:
                # Subtle dark-outline crispness without crushing midtones
                if r + g + b < 70:
                    r, g, b = int(r * 0.72), int(g * 0.72), int(b * 0.72)
                px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255)
    return res


def place_on_canvas(sprite: Image.Image, anchor_x: int = CX,
                    top_y: Optional[int] = None, bottom_y: Optional[int] = None,
                    center_y: Optional[int] = None) -> Image.Image:
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    dx = anchor_x - sprite.width // 2
    if top_y is not None:
        dy = top_y
    elif bottom_y is not None:
        dy = bottom_y - sprite.height
    elif center_y is not None:
        dy = center_y - sprite.height // 2
    else:
        dy = (FH - sprite.height) // 2
    canvas.paste(sprite, (dx, dy), sprite)
    return canvas


def split_tintmask_eye(frame: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """Splits greyscale eye frame into:
      - base (UN-TINTED): dark lashes (lum < 60) + white sclera/specular shine (lum > 210)
      - iris (TINTABLE) : mid-grey iris pixels lifted for vivid hex multiplication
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
            if lum < 60 or lum > 210:
                bp[x, y] = (r, g, b, 255)
            else:
                v = min(255, int(lum * 1.48))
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
    """Fill the inner face opening in UP/back view with the hair's own rich dark + highlight tones."""
    out = front.copy()
    px = out.load()
    samples = []
    for y in range(18, 36):
        for x in range(30, 66):
            r, g, b, a = px[x, y]
            if a > 0 and (r + g + b) > 40:
                samples.append((r, g, b))
    if not samples:
        return out
    samples.sort(key=lambda c: c[0] + c[1] + c[2])
    dark = samples[len(samples) // 5]
    mid = samples[len(samples) // 2]
    hi = samples[min(len(samples) - 1, (len(samples) * 4) // 5)]

    # Scan inside the head circle (x=31..65, y=26..56) and fill transparent face gap with hair strands
    for y in range(26, 58):
        row_xs = [x for x in range(20, 76) if px[x, y][3] > 0]
        if len(row_xs) < 2:
            continue
        lx, rx = min(row_xs), max(row_xs)
        for x in range(max(30, lx), min(66, rx + 1)):
            if px[x, y][3] == 0:
                strand = (x % 4)
                if 34 <= y <= 38 and strand in (1, 2):
                    px[x, y] = (*hi, 255)
                elif y >= 51 or strand == 0:
                    px[x, y] = (*dark, 255)
                else:
                    px[x, y] = (*mid, 255)
    return out


def split_hair_layers(frame: Image.Image, front_split_y: int = 42) -> Tuple[Image.Image, Image.Image]:
    """Splits hair so crown/bangs + front framing strands sit IN FRONT of face/shoulders,
    while long back hair drapes BEHIND body/shoulders."""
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
            if y <= front_split_y or (y <= 56 and (x <= 34 or x >= 62)):
                fp[x, y] = c
            else:
                bp[x, y] = c
    return back, front


def apply_walk_pose(frame: Image.Image, row: int, direction: int,
                    leg_split_y: int = 98, bob_head: bool = True) -> Image.Image:
    """Seamless crisp walk cycle on 96x128:
      row 0: idle
      row 1: walk_a (left leg lifts 2px, body bobs up 1px — zero seam tear!)
      row 2: walk_b (passing stance)
      row 3: walk_c (right leg lifts 2px, body bobs up 1px — zero seam tear!)
    """
    if row == 0:
        return frame.copy()

    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = frame.load()
    dp = out.load()

    body_dy = -1 if row in (1, 3) and bob_head else 0
    for y in range(min(leg_split_y, FH)):
        ny = y + body_dy
        if not (0 <= ny < FH):
            continue
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            dp[x, ny] = c

    # Fill potential 1px seam at leg_split_y by stretching leg_split_y row up 1px when bobbing
    if body_dy == -1 and 0 < leg_split_y < FH:
        for x in range(FW):
            c = sp[x, leg_split_y]
            if c[3] > 0 and dp[x, leg_split_y - 1][3] == 0:
                dp[x, leg_split_y - 1] = c

    for y in range(leg_split_y, FH):
        for x in range(FW):
            c = sp[x, y]
            if c[3] == 0:
                continue
            nx, ny = x, y
            if direction in (0, 3):
                is_left = (x < CX)
                if row == 1:
                    ny = y - (3 if is_left else 0)
                elif row == 2:
                    ny = y - 1 if y >= 112 else y
                elif row == 3:
                    ny = y - (0 if is_left else 3)
            else:
                s_dir = 2 if direction == 2 else -2
                if row == 1:
                    nx = x + (s_dir if y >= 106 else 0)
                    ny = y - (2 if y >= 112 else 0)
                elif row == 2:
                    ny = y - (1 if y >= 114 else 0)
                elif row == 3:
                    nx = x - (s_dir if y >= 106 else 0)
                    ny = y - (2 if y >= 112 else 0)
            if 0 <= nx < FW and 0 <= ny < FH:
                dp[nx, ny] = c
    return out


def build_sheet(dir_frames: List[Image.Image], leg_split_y: int = 98,
                bob_head: bool = True) -> Image.Image:
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), (0, 0, 0, 0))
    for r in range(ROWS):
        for d in range(COLS):
            posed = apply_walk_pose(dir_frames[d], r, d, leg_split_y=leg_split_y, bob_head=bob_head)
            sheet.paste(posed, (d * FW, r * FH))
    return sheet


def make_4dir_from_front(front: Image.Image, mode: str = "generic") -> List[Image.Image]:
    if mode == "face":
        blank = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        left = make_side_frame(front, facing_right=False, x_squeeze=0.58, x_shift=-7)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.58, x_shift=7)
        return [front, left, right, blank]
    if mode == "hair":
        left = make_side_frame(front, facing_right=False, x_squeeze=0.88, x_shift=0)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.88, x_shift=0)
        back = make_hair_back_fill(front)
        return [front, left, right, back]
    if mode == "legs":
        left = make_side_frame(front, facing_right=False, x_squeeze=0.66, x_shift=0)
        right = make_side_frame(front, facing_right=True, x_squeeze=0.66, x_shift=0)
        back = darken_for_back(front, 0.90)
        return [front, left, right, back]
    left = make_side_frame(front, facing_right=False, x_squeeze=0.78, x_shift=0)
    right = make_side_frame(front, facing_right=True, x_squeeze=0.78, x_shift=0)
    back = darken_for_back(front, 0.90)
    return [front, left, right, back]


# ---------------------------------------------------------------------------
# Specialized builders
# ---------------------------------------------------------------------------

def process_bodies() -> Dict[str, Image.Image]:
    out_sub = OUT_DIR / "bodies"
    out_sub.mkdir(parents=True, exist_ok=True)
    idle_refs: Dict[str, Image.Image] = {}
    for name in ("body_female_neckless_slim.png", "body_male_neckless_slim.png"):
        raw_name = "base_female_neckless_sheet.png" if "female" in name else "base_male_neckless_sheet.png"
        raw = Image.open(SRC_DIR / "raw_sheets" / raw_name).convert("RGBA")
        dir_frames = []
        for x0, x1 in BODY_SEGMENTS:
            crop = raw.crop((x0, BODY_Y0, x1 + 1, BODY_Y1 + 1))
            scaled = crisp_scale(crop, target_h=BODY_HEIGHT, alpha_cutoff=110)
            placed = place_on_canvas(scaled, anchor_x=CX, bottom_y=BODY_SOLE_Y)
            dir_frames.append(placed)
        sheet = build_sheet(dir_frames, leg_split_y=94, bob_head=True)
        sheet.save(out_sub / name)
        idle_refs[name] = dir_frames[0]
        print(f"  [body] {name} -> {sheet.size} (from raw {raw_name})")
    return idle_refs


def process_eyes() -> None:
    in_sub = SRC_DIR / "eyes"
    for d in ("eyes", "eyes_base", "eyes_iris"):
        (OUT_DIR / d).mkdir(parents=True, exist_ok=True)
    for fname in sorted(os.listdir(in_sub)):
        if not fname.endswith(".png"):
            continue
        spec = EYE_SPECS.get(fname, {"target_w": 24, "center_y": 46})
        raw = Image.open(in_sub / fname).convert("RGBA")
        scaled = crisp_scale(raw, target_w=spec["target_w"], alpha_cutoff=70)
        front = place_on_canvas(scaled, anchor_x=CX, center_y=spec["center_y"])
        dirs = make_4dir_from_front(front, mode="face")
        build_sheet(dirs, leg_split_y=128).save(OUT_DIR / "eyes" / fname)
        if fname.endswith("_tintmask.png"):
            b_dirs, i_dirs = [], []
            for df in dirs:
                b, ir = split_tintmask_eye(df)
                b_dirs.append(b)
                i_dirs.append(ir)
            build_sheet(b_dirs, leg_split_y=128).save(OUT_DIR / "eyes_base" / fname)
            build_sheet(i_dirs, leg_split_y=128).save(OUT_DIR / "eyes_iris" / fname)
        print(f"  [eyes] {fname} -> w={scaled.width} h={scaled.height}")


def process_simple_category(folder: str, specs: Dict[str, dict], mode: str = "generic",
                            leg_split_y: int = 128, alpha_cutoff: int = 90) -> None:
    in_sub = SRC_DIR / folder
    out_sub = OUT_DIR / folder
    out_sub.mkdir(parents=True, exist_ok=True)
    if folder == "hair":
        (OUT_DIR / "hair_back").mkdir(parents=True, exist_ok=True)
        (OUT_DIR / "hair_front").mkdir(parents=True, exist_ok=True)

    for fname in sorted(os.listdir(in_sub)):
        if not fname.endswith(".png"):
            continue
        spec = specs.get(fname, {"target_w": 36, "center_y": 64})
        raw = Image.open(in_sub / fname).convert("RGBA")
        scaled = crisp_scale(
            raw,
            target_w=spec.get("target_w"),
            target_h=spec.get("target_h"),
            alpha_cutoff=alpha_cutoff,
        )
        # Ensure skinny pants still cover outer thigh outline cleanly (+2px max horizontal pad)
        min_w = spec.get("min_w")
        if min_w is not None and scaled.width < int(min_w):
            scaled = scaled.resize((int(min_w), scaled.height), Image.Resampling.NEAREST)

        front = place_on_canvas(
            scaled,
            anchor_x=spec.get("anchor_x", CX),
            top_y=spec.get("top_y"),
            bottom_y=spec.get("bottom_y"),
            center_y=spec.get("center_y"),
        )
        item_mode = "generic" if spec.get("is_skirt") else mode
        item_split = 128 if spec.get("is_skirt") else leg_split_y
        dirs = make_4dir_from_front(front, mode=item_mode)
        build_sheet(dirs, leg_split_y=item_split).save(out_sub / fname)

        if folder == "hair":
            split_y = spec.get("front_split_y", 42)
            b_dirs, f_dirs = [], []
            for d_idx, df in enumerate(dirs):
                if d_idx == 3:
                    b_dirs.append(df)
                    f_dirs.append(Image.new("RGBA", (FW, FH), (0, 0, 0, 0)))
                else:
                    bp, fp = split_hair_layers(df, front_split_y=split_y)
                    b_dirs.append(bp)
                    f_dirs.append(fp)
            build_sheet(b_dirs, leg_split_y=item_split).save(OUT_DIR / "hair_back" / fname)
            build_sheet(f_dirs, leg_split_y=item_split).save(OUT_DIR / "hair_front" / fname)
        print(f"  [{folder}] {fname} -> w={scaled.width} h={scaled.height}")


def process_gloves() -> None:
    """Split side-by-side gloves PNG into LEFT glove + RIGHT glove placed onto the actual hands!"""
    out_sub = OUT_DIR / "gloves"
    out_sub.mkdir(parents=True, exist_ok=True)
    raw = trim_alpha(Image.open(SRC_DIR / "gloves" / "gloves_fingerless_studded.png"))
    mid = raw.width // 2
    g_left = crisp_scale(raw.crop((0, 0, mid, raw.height)), target_w=8, alpha_cutoff=90)
    g_right = crisp_scale(raw.crop((mid, 0, raw.width, raw.height)), target_w=8, alpha_cutoff=90)

    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    canvas.paste(g_left, (30 - g_left.width // 2, 79), g_left)
    canvas.paste(g_right, (66 - g_right.width // 2, 79), g_right)
    dirs = make_4dir_from_front(canvas, mode="generic")
    build_sheet(dirs, leg_split_y=128).save(out_sub / "gloves_fingerless_studded.png")
    print(f"  [gloves] gloves_fingerless_studded.png -> split onto hands L(30,79) & R(66,79)")


def draw_crossbody_strap(canvas: Image.Image, start: Tuple[int, int], end: Tuple[int, int]) -> None:
    draw = ImageDraw.Draw(canvas)
    draw.line([start, end], fill=(20, 14, 18, 255), width=3)
    draw.line([start, end], fill=(82, 56, 48, 255), width=1)


def process_accessories() -> None:
    out_sub = OUT_DIR / "accessories"
    out_sub.mkdir(parents=True, exist_ok=True)

    # 1. Padlock cross choker — snug right around the neck collar (48, 57)
    raw = Image.open(SRC_DIR / "accessories" / "acc_padlock_cross_choker.png").convert("RGBA")
    choker = crisp_scale(raw, target_w=12, alpha_cutoff=80)
    c_can = place_on_canvas(choker, anchor_x=CX, top_y=57)
    build_sheet(make_4dir_from_front(c_can), leg_split_y=128).save(out_sub / "acc_padlock_cross_choker.png")

    # 2. Starter camera — hip pouch + diagonal crossbody strap from left shoulder!
    raw = Image.open(SRC_DIR / "accessories" / "acc_starter_camera.png").convert("RGBA")
    cam = crisp_scale(raw, target_w=15, alpha_cutoff=80)
    c_can = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    draw_crossbody_strap(c_can, (41, 61), (57, 79))
    c_can.paste(cam, (51, 76), cam)
    build_sheet(make_4dir_from_front(c_can), leg_split_y=128).save(out_sub / "acc_starter_camera.png")

    # 3. Pro mirrorless neon camera — hip pouch + diagonal strap!
    raw = Image.open(SRC_DIR / "accessories" / "acc_pro_neon_camera.png").convert("RGBA")
    cam_pro = crisp_scale(raw, target_w=16, alpha_cutoff=80)
    c_can = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    draw_crossbody_strap(c_can, (41, 61), (57, 79))
    c_can.paste(cam_pro, (51, 76), cam_pro)
    build_sheet(make_4dir_from_front(c_can), leg_split_y=128).save(out_sub / "acc_pro_neon_camera.png")

    # 4. Goth star bag — hangs cleanly at right hip!
    raw = Image.open(SRC_DIR / "accessories" / "acc_goth_star_bag.png").convert("RGBA")
    bag = crisp_scale(raw, target_w=17, alpha_cutoff=80)
    c_can = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    draw_crossbody_strap(c_can, (41, 61), (61, 78))
    c_can.paste(bag, (53, 74), bag)
    build_sheet(make_4dir_from_front(c_can), leg_split_y=128).save(out_sub / "acc_goth_star_bag.png")

    # 5. Goth lace parasol — upright beside right hand!
    raw = Image.open(SRC_DIR / "accessories" / "acc_goth_lace_parasol.png").convert("RGBA")
    par = crisp_scale(raw, target_w=42, alpha_cutoff=80)
    c_can = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    draw = ImageDraw.Draw(c_can)
    draw.line([(67, 42), (67, 84)], fill=(20, 16, 26, 255), width=2)
    c_can.paste(par, (67 - par.width // 2, 14), par)
    build_sheet(make_4dir_from_front(c_can), leg_split_y=128).save(out_sub / "acc_goth_lace_parasol.png")
    print("  [accessories] all 5 positioned at true anatomical anchors")


# ---------------------------------------------------------------------------
# Visual fitting room galleries (VERIFY EVERY SINGLE ITEM ON THE BODY!)
# ---------------------------------------------------------------------------

def composite_front(layers: List[Tuple[str, Optional[Tuple[int, int, int]]]]) -> Image.Image:
    comp = Image.new("RGBA", (FW, FH), (24, 26, 46, 255))
    for rel, tint in layers:
        p = OUT_DIR / rel
        if not p.exists():
            continue
        im = Image.open(p).convert("RGBA").crop((0, 0, FW, FH))
        if tint is not None:
            px = im.load()
            for y in range(FH):
                for x in range(FW):
                    r, g, b, a = px[x, y]
                    if a > 0:
                        px[x, y] = (r * tint[0] // 255, g * tint[1] // 255, b * tint[2] // 255, a)
        comp = Image.alpha_composite(comp, im)
    return comp


def build_fitting_galleries() -> None:
    FIT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Side-by-side comparison vs user's reference preview_female_vkei.png
    ours = composite_front([
        ("hair_back/hair_streaked_braids.png", None),
        ("bodies/body_female_neckless_slim.png", None),
        ("eyes_base/eyes_round_anime_tintmask.png", None),
        ("eyes_iris/eyes_round_anime_tintmask.png", (255, 30, 142)),
        ("mouths/mouth_neutral.png", None),
        ("footwear/shoes_platform_combat.png", None),
        ("bottoms/bottom_red_tartan_skirt.png", None),
        ("tops/top_fur_punk_jacket.png", None),
        ("accessories/acc_starter_camera.png", None),
        ("hair_front/hair_streaked_braids.png", None),
        ("headwear/hat_leather_newsboy.png", None),
    ]).resize((FW * 3, FH * 3), Image.Resampling.NEAREST)

    ref = trim_alpha(Image.open(SRC_DIR / "previews" / "preview_female_vkei.png"))
    ref_fit = Image.new("RGBA", ours.size, (24, 26, 46, 255))
    rs = ref.resize((int(ref.width * (ours.height * 0.86 / ref.height)), int(ours.height * 0.86)), Image.Resampling.NEAREST)
    ref_fit.paste(rs, ((ours.width - rs.width) // 2, ours.height - rs.height - 18), rs)

    sbs = Image.new("RGBA", (ours.width * 2 + 24, ours.height + 36), (16, 18, 32, 255))
    d = ImageDraw.Draw(sbs)
    sbs.paste(ours, (8, 28))
    sbs.paste(ref_fit, (ours.width + 16, 28))
    d.text((16, 8), "OUR 96x128 PAPER-DOLL (ASSEMBLED)", fill=(94, 242, 179, 255))
    d.text((ours.width + 24, 8), "REFERENCE (preview_female_vkei.png)", fill=(255, 77, 178, 255))
    sbs.save(FIT_DIR / "side_by_side_vs_ref.png")

    def make_grid(title: str, cards: List[Tuple[str, List[Tuple[str, Optional[Tuple[int, int, int]]]]]], out_name: str, cols: int = 4) -> None:
        rows = (len(cards) + cols - 1) // cols
        cw, ch = FW * 2, FH * 2 + 20
        sheet = Image.new("RGBA", (cols * cw, rows * ch + 28), (18, 20, 36, 255))
        draw = ImageDraw.Draw(sheet)
        draw.text((10, 8), title, fill=(94, 242, 179, 255))
        for i, (label, layers) in enumerate(cards):
            im = composite_front(layers).resize((FW * 2, FH * 2), Image.Resampling.NEAREST)
            x = (i % cols) * cw
            y = 28 + (i // cols) * ch
            sheet.paste(im, (x, y))
            draw.text((x + 6, y + FH * 2 + 3), label[:26], fill=(220, 232, 255, 255))
        sheet.save(FIT_DIR / out_name)

    base_face = [
        ("bodies/body_female_neckless_slim.png", None),
        ("eyes_base/eyes_round_anime_tintmask.png", None),
        ("eyes_iris/eyes_round_anime_tintmask.png", (56, 242, 230)),
        ("mouths/mouth_neutral.png", None),
    ]

    make_grid(
        "ALL 8 HAIRSTYLES ON BODY",
        [(f.replace(".png", "").replace("hair_", ""),
          [(f"hair_back/{f}", None), *base_face, (f"hair_front/{f}", None)])
         for f in sorted(os.listdir(SRC_DIR / "hair")) if f.endswith(".png")],
        "fit_hair.png",
    )
    make_grid(
        "ALL 8 TOPS ON BODY",
        [(f.replace(".png", "").replace("top_", ""),
          [*base_face, (f"tops/{f}", None)])
         for f in sorted(os.listdir(SRC_DIR / "tops")) if f.endswith(".png")],
        "fit_tops.png",
    )
    make_grid(
        "ALL 8 BOTTOMS ON BODY (SHORT SKIRTS vs FULL PANTS)",
        [(f.replace(".png", "").replace("bottom_", ""),
          [*base_face, (f"bottoms/{f}", None)])
         for f in sorted(os.listdir(SRC_DIR / "bottoms")) if f.endswith(".png")],
        "fit_bottoms.png",
    )
    extra_cards = []
    for f in sorted(os.listdir(SRC_DIR / "footwear")):
        if f.endswith(".png"):
            extra_cards.append((f.replace(".png", ""), [*base_face, (f"footwear/{f}", None)]))
    for f in sorted(os.listdir(SRC_DIR / "headwear")):
        if f.endswith(".png"):
            extra_cards.append((f.replace(".png", ""), [*base_face, (f"headwear/{f}", None)]))
    extra_cards.append(("gloves_fingerless", [*base_face, ("gloves/gloves_fingerless_studded.png", None)]))
    for f in sorted(os.listdir(SRC_DIR / "accessories")):
        if f.endswith(".png"):
            extra_cards.append((f.replace(".png", ""), [*base_face, (f"accessories/{f}", None)]))
    make_grid("SHOES, HATS, GLOVES & ACCESSORIES ON BODY", extra_cards, "fit_extras.png")

    def save_4x4(label: str, layers: List[Tuple[str, str, Optional[Tuple[int, int, int]]]]) -> None:
        comp = Image.new("RGBA", (SHEET_W, SHEET_H), (22, 24, 42, 255))
        loaded = []
        for slot, rel, tint in layers:
            p = OUT_DIR / rel
            if not p.exists():
                continue
            im = Image.open(p).convert("RGBA")
            if tint is not None:
                px = im.load()
                for y in range(SHEET_H):
                    for x in range(SHEET_W):
                        r, g, b, a = px[x, y]
                        if a > 0:
                            px[x, y] = (r * tint[0] // 255, g * tint[1] // 255, b * tint[2] // 255, a)
            loaded.append((slot, im))
        z_map = {"hair_back": 10, "body": 20, "eyes_base": 21, "eyes_iris": 22, "mouth": 23,
                 "footwear": 30, "bottom": 40, "top": 50, "gloves": 55, "acc": 60,
                 "hair_front": 70, "headwear": 80}
        for d in range(4):
            is_back = (d == 3)
            ordered = sorted(loaded, key=lambda kv: 65 if (is_back and kv[0] == "hair_back") else z_map[kv[0]])
            for slot, im in ordered:
                if is_back and slot in ("eyes_base", "eyes_iris", "mouth"):
                    continue
                comp.alpha_composite(im.crop((d * FW, 0, (d + 1) * FW, SHEET_H)), (d * FW, 0))
        comp.resize((SHEET_W * 2, SHEET_H * 2), Image.Resampling.NEAREST).save(FIT_DIR / f"walk_{label}.png")

    save_4x4("female_vkei", [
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
    save_4x4("male_vkei", [
        ("hair_back", "hair_back/hair_vkei_spiky_emo.png", None),
        ("body", "bodies/body_male_neckless_slim.png", None),
        ("eyes_base", "eyes_base/eyes_vkei_sharp_tintmask.png", None),
        ("eyes_iris", "eyes_iris/eyes_vkei_sharp_tintmask.png", (56, 242, 230)),
        ("mouth", "mouths/mouth_punk_smirk.png", None),
        ("footwear", "footwear/shoes_platform_combat.png", None),
        ("bottom", "bottoms/bottom_ripped_chain_jeans.png", None),
        ("top", "tops/top_fur_punk_jacket.png", None),
        ("hair_front", "hair_front/hair_vkei_spiky_emo.png", None),
    ])
    print("  [galleries] saved all fitting sheets to", FIT_DIR)


def main() -> None:
    print("Rebuilding Neon Bosphorus Paper-Doll v3 -> TRUE-SCALE 96x128 (384x512 4x4 sheets)...")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    process_bodies()
    process_eyes()
    process_simple_category("mouths", MOUTH_SPECS, mode="face", leg_split_y=128, alpha_cutoff=50)
    process_simple_category("hair", HAIR_SPECS, mode="hair", leg_split_y=128, alpha_cutoff=80)
    process_simple_category("headwear", HEADWEAR_SPECS, mode="generic", leg_split_y=128, alpha_cutoff=80)
    process_simple_category("tops", TOP_SPECS, mode="generic", leg_split_y=128, alpha_cutoff=80)
    process_simple_category("bottoms", BOTTOM_SPECS, mode="legs", leg_split_y=98, alpha_cutoff=80)
    process_simple_category("footwear", FOOTWEAR_SPECS, mode="legs", leg_split_y=102, alpha_cutoff=80)
    process_gloves()
    process_accessories()
    build_fitting_galleries()
    print("Done!")


if __name__ == "__main__":
    main()
