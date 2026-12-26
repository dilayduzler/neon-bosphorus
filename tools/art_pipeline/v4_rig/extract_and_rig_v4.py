#!/usr/bin/env python3
"""
Neon Bosphorus — Paper-Doll v4 Rigged 4-Direction Pipeline
----------------------------------------------------------
Extracts true 3-view (DOWN | RIGHT | UP) pixel-art layers from AI-generated
turnaround sheets aligned to canonical_3view_female.png (1200x675), mirrors
RIGHT -> LEFT, builds hand-pixelled 4-direction profile eyes/mouths, builds
anatomically-fitted 4-direction layers for items still awaiting AI sheets, and
applies a shared tear-free joint-rigged 4-row walk cycle to all layers.

Output:
  game/assets/paper_doll/sprites/{bodies,hair_back,hair_front,hair,eyes_base,
    eyes_iris,eyes,mouths,footwear,bottoms,tops,gloves,accessories,headwear}/*.png
  Each sheet is 384x512 (4 columns x 4 rows of 96x128 frames):
    Cols: 0=down, 1=left, 2=right, 3=up
    Rows: 0=idle, 1=walk_a, 2=walk_b, 3=walk_c
"""

from __future__ import annotations

import json
import math
import os
from collections import Counter
from pathlib import Path
from typing import Dict, List, Optional, Tuple

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
RIG_DIR = Path(__file__).resolve().parent
GEN_DIR = RIG_DIR / "generated" / "new"
SRC_V3 = ROOT / "tools" / "art_pipeline" / "source_v3" / "sprites"
OUT_SPRITES = ROOT / "game" / "assets" / "paper_doll" / "sprites" / "new"
QA_DIR = ROOT / "qa_output" / "v4_fitting"
CATALOG_PATH = ROOT / "game" / "assets" / "paper_doll" / "wardrobe_catalog.json"

TW, TH = 1200, 675
T_GROUND_Y = 600
T_TOP_Y = 140
T_BODY_H = 460
T_CENTERS = [200, 600, 1000]  # DOWN, RIGHT, UP

FW, FH = 96, 128
F_GROUND_Y = 120
F_TOP_Y = 24
F_BODY_H = 96
F_CX = 48
SCALE = T_BODY_H / F_BODY_H  # ~4.7917

# Color utilities
RGBA = Tuple[int, int, int, int]
RGB = Tuple[int, int, int]


def cdist(a: RGB, b: RGB) -> float:
    return math.sqrt((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2)


def lum(c: RGB) -> float:
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def scale_rgb(c: RGBA, factor: float) -> RGBA:
    if c[3] == 0:
        return (0, 0, 0, 0)
    return (
        max(0, min(255, int(round(c[0] * factor)))),
        max(0, min(255, int(round(c[1] * factor)))),
        max(0, min(255, int(round(c[2] * factor)))),
        c[3],
    )


def shade_towards(c: RGBA, target: RGB, t: float) -> RGBA:
    if c[3] == 0:
        return (0, 0, 0, 0)
    return (
        int(round(c[0] * (1 - t) + target[0] * t)),
        int(round(c[1] * (1 - t) + target[1] * t)),
        int(round(c[2] * (1 - t) + target[2] * t)),
        c[3],
    )


def is_green_bg(r: int, g: int, b: int) -> bool:
    return g > 165 and r < 110 and b < 110


def is_magenta_bg(r: int, g: int, b: int) -> bool:
    if r > 165 and g < 110 and b > 165:
        return True
    if min(r, b) - g > 95 and r > 120 and b > 120:
        return True
    return False


def despill_green(r: int, g: int, b: int) -> RGB:
    """Remove neon green JPEG chroma bleed on silhouette edge pixels."""
    if g > max(r, b) + 30:
        cap = (r + b) // 2 + 8
        return (r, min(g, cap), b)
    return (r, g, b)


def despill_magenta(r: int, g: int, b: int) -> RGB:
    """Remove purple/pink JPEG chroma bleed on silhouette edge pixels."""
    if r > g + 35 and b > g + 35 and min(r, b) - g > 40:
        m = min(r, b)
        # Keep intentional bright cyan/red/pink hair highlights unless obviously neutral bg bleed
        if abs(r - b) < 55 and g < 150:
            lum_v = int(g * 0.6 + min(r, b) * 0.18)
            return (lum_v, lum_v, lum_v)
    return (r, g, b)


def is_skin_color(r: int, g: int, b: int) -> bool:
    return r > 195 and g > 145 and b > 120 and r >= g >= b - 15 and (r - b) > 18


def is_outline_color(r: int, g: int, b: int) -> bool:
    return r < 48 and g < 42 and b < 52


def clean_orphans(im: Image.Image, min_neighbors: int = 1) -> Image.Image:
    px = im.load()
    w, h = im.size
    to_clear = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            n = 0
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                    n += 1
            if n < min_neighbors:
                to_clear.append((x, y))
    for x, y in to_clear:
        px[x, y] = (0, 0, 0, 0)
    return im


def add_crisp_outline(im: Image.Image, color: RGBA = (14, 10, 18, 255)) -> Image.Image:
    out = im.copy()
    src = im.load()
    dst = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                    dst[x, y] = color
                    break
    return out


def crop_content(im: Image.Image) -> Image.Image:
    bbox = im.getbbox()
    return im.crop(bbox) if bbox else im


def flip_h(im: Image.Image) -> Image.Image:
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def paste_over(dst: Image.Image, src: Image.Image, xy: Tuple[int, int] = (0, 0)) -> None:
    dst.alpha_composite(src, xy)


def panel_to_rt(src_1200: Image.Image, panel_idx: int) -> Image.Image:
    """Crisp nearest/center-sampled conversion of a 1200x675 RGBA panel to 96x128."""
    cx_src = T_CENTERS[panel_idx]
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    spx = src_1200.load()
    opx = out.load()
    for ry in range(FH):
        sy0 = int(math.floor(T_TOP_Y + (ry - F_TOP_Y - 0.5) * SCALE))
        sy1 = int(math.ceil(T_TOP_Y + (ry - F_TOP_Y + 0.5) * SCALE))
        sy_c = int(round(T_TOP_Y + (ry - F_TOP_Y) * SCALE))
        if sy_c < 0 or sy_c >= TH:
            continue
        for rx in range(FW):
            sx0 = int(math.floor(cx_src + (rx - F_CX - 0.5) * SCALE))
            sx1 = int(math.ceil(cx_src + (rx - F_CX + 0.5) * SCALE))
            sx_c = int(round(cx_src + (rx - F_CX) * SCALE))
            if sx_c < 0 or sx_c >= TW:
                continue
            # Sample small grid inside pixel cell for anti-speckle majority alpha + sharp color
            opaque = []
            dark_cnt = 0
            total = 0
            for sy in range(max(0, sy0), min(TH, max(sy0 + 1, sy1))):
                for sx in range(max(0, sx0), min(TW, max(sx0 + 1, sx1))):
                    total += 1
                    c = spx[sx, sy]
                    if c[3] >= 128:
                        opaque.append(c)
                        if is_outline_color(c[0], c[1], c[2]):
                            dark_cnt += 1
            if total == 0 or len(opaque) * 2 < total:
                continue
            # Prefer dark outline if outline occupies >= 35% of opaque samples so lines stay crisp
            if dark_cnt >= max(1, int(len(opaque) * 0.42)):
                darks = [c for c in opaque if is_outline_color(c[0], c[1], c[2])]
                rr = sum(c[0] for c in darks) // len(darks)
                gg = sum(c[1] for c in darks) // len(darks)
                bb = sum(c[2] for c in darks) // len(darks)
                opx[rx, ry] = (rr, gg, bb, 255)
            else:
                # Center-weighted color from non-outline pixels (avoids muddy averaging)
                cc = spx[sx_c, sy_c]
                if cc[3] >= 128 and not is_outline_color(cc[0], cc[1], cc[2]):
                    opx[rx, ry] = (cc[0], cc[1], cc[2], 255)
                else:
                    # Pick median-ish most saturated / non-outline sample
                    non_d = [c for c in opaque if not is_outline_color(c[0], c[1], c[2])]
                    pick = non_d[len(non_d) // 2] if non_d else opaque[len(opaque) // 2]
                    opx[rx, ry] = (pick[0], pick[1], pick[2], 255)
    return out


# ---------------------------------------------------------------------------
# 1. Load Canonical Base Templates & Build True 4-Dir Bodies
# ---------------------------------------------------------------------------

def load_template_rgba(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGB")
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ipx = im.load()
    opx = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b = ipx[x, y]
            if is_magenta_bg(r, g, b):
                continue
            opx[x, y] = (r, g, b, 255)
    return out


def make_male_body_frames(female_frames: List[Image.Image]) -> List[Image.Image]:
    """Subtly broader shoulders & flatter chest on canonical male mannequin."""
    out_frames: List[Image.Image] = []
    for d, fr in enumerate(female_frames):
        im = fr.copy()
        px = im.load()
        if d in (0, 3):  # DOWN / UP — broaden upper torso/shoulders by 1px each side
            src = fr.copy().load()
            for y in range(59, 76):
                # expand outer dark pixel left/right by 1
                xs = [x for x in range(FW) if src[x, y][3] > 0]
                if not xs:
                    continue
                lx, rx = min(xs), max(xs)
                if y <= 67:
                    if lx > 1:
                        px[lx - 1, y] = src[lx, y]
                        px[lx, y] = src[min(lx + 1, FW - 1), y]
                    if rx < FW - 2:
                        px[rx + 1, y] = src[rx, y]
                        px[rx, y] = src[max(rx - 1, 0), y]
        elif d == 2:  # RIGHT — slightly flatter chest contour at y=63..69
            src = fr.copy().load()
            for y in range(63, 70):
                xs = [x for x in range(FW) if src[x, y][3] > 0]
                if xs and max(xs) >= 57:
                    mx = max(xs)
                    px[mx, y] = (0, 0, 0, 0)
                    px[mx - 1, y] = src[mx, y]
        # Slightly cooler neutral tank shading for male
        for y in range(60, 92):
            for x in range(FW):
                r, g, b, a = px[x, y]
                if a > 0 and r < 95 and g < 95 and b < 105 and not is_outline_color(r, g, b):
                    px[x, y] = (max(0, r - 6), max(0, g - 4), max(0, b + 4), 255)
        out_frames.append(im)
    # Re-mirror RIGHT -> LEFT so male L/R are symmetric
    out_frames[1] = flip_h(out_frames[2])
    return out_frames


# ---------------------------------------------------------------------------
# 2. Extract Changes-Only Layers from 13 AI-Generated 3-View Sheets
# ---------------------------------------------------------------------------

def key_generated_sheet(jpg_path: Path) -> Image.Image:
    raw = Image.open(jpg_path).convert("RGB").resize((TW, TH), Image.Resampling.NEAREST)
    out = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    ipx = raw.load()
    opx = out.load()
    # Auto-detect green chroma screen (used for magenta-accent items like bottom_cyber_bondage_pants)
    cr, cg, cb = ipx[2, 2]
    use_green = is_green_bg(cr, cg, cb)
    for y in range(TH):
        for x in range(TW):
            r, g, b = ipx[x, y]
            if (use_green and is_green_bg(r, g, b)) or (not use_green and is_magenta_bg(r, g, b)):
                continue
            opx[x, y] = (r, g, b, 255)

    # Despill magenta fringe within 2px of transparent bg
    bg_near = set()
    for y in range(TH):
        for x in range(TW):
            if opx[x, y][3] == 0:
                continue
            near = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-2, 0), (2, 0), (0, -2), (0, 2)):
                nx, ny = x + dx, y + dy
                if nx < 0 or nx >= TW or ny < 0 or ny >= TH or opx[nx, ny][3] == 0:
                    near = True
                    break
            if near:
                bg_near.add((x, y))
    for x, y in bg_near:
        r, g, b, a = opx[x, y]
        nr, ng, nb = despill_green(r, g, b) if use_green else despill_magenta(r, g, b)
        opx[x, y] = (nr, ng, nb, a)
    return out


def extract_ai_item(
    gen_rgba: Image.Image,
    base_rgba: Image.Image,
    slot: str,
    item_id: str = "",
) -> Dict[str, List[Image.Image]]:
    """
    Compare gen_rgba vs base_rgba (both 1200x675) and isolate ONLY garment/hair
    pixels per panel, preserving crisp dark outlines adjacent to changed pixels.
    Returns dict of layer_key -> [DOWN, LEFT, RIGHT, UP] at 96x128.
    """
    gpx = gen_rgba.load()
    bpx = base_rgba.load()
    # Build raw changed/garment mask in 1200x675 space
    keep = [[False] * TW for _ in range(TH)]
    for p_idx in range(3):
        x0, x1 = p_idx * 400, (p_idx + 1) * 400
        # Y window bounds per slot (in 1200x675 template space)
        if slot == "hair":
            yr = (70, 560)
        elif slot == "headwear":
            yr = (60, 290)
        elif slot == "top":
            # Allow long coats/trench/cardigan hems to reach mid-thigh cleanly
            yr = (285, 550) if item_id == "top_vkei_belted_trench" else (285, 485)
        elif slot == "bottom":
            # Full pants/tights reach ankles (y~596) while bare feet stay excluded by skin check
            yr = (375, 598)
        elif slot == "footwear":
            yr = (465, 610)
        else:
            yr = (60, 610)

        for y in range(yr[0], yr[1]):
            for x in range(x0, x1):
                gc = gpx[x, y]
                if gc[3] == 0:
                    continue
                bc = bpx[x, y]
                g_rgb = gc[:3]
                b_rgb = bc[:3]
                d = cdist(g_rgb, b_rgb) if bc[3] > 0 else 999.0

                if slot == "hair":
                    # Never keep unchanged bare skin face/ears/legs/hands/tank
                    if bc[3] > 0 and is_skin_color(*b_rgb) and is_skin_color(*g_rgb) and d < 35:
                        continue
                    if bc[3] > 0 and d < 28:
                        # Might be black hair overlapping dark tank top or outline
                        if is_outline_color(*g_rgb) and y < 290:
                            # Keep outline if near changed non-skin hair pixel (second pass handles it)
                            continue
                        if y > 305 and lum(b_rgb) < 75 and lum(g_rgb) < 75 and d < 22:
                            continue
                        continue
                    keep[y][x] = True

                elif slot == "headwear":
                    if bc[3] > 0 and d < 28:
                        continue
                    if bc[3] > 0 and is_skin_color(*g_rgb) and is_skin_color(*b_rgb) and d < 38:
                        continue
                    keep[y][x] = True

                elif slot == "top":
                    # Keep changed torso/arm/sleeve pixels + dark fabric over tank area
                    if y < 292:
                        continue
                    if bc[3] > 0 and is_skin_color(*b_rgb) and is_skin_color(*g_rgb) and d < 30:
                        continue
                    # Preserve dark clothing covering the base black tank (y=302..418)
                    if bc[3] > 0 and 300 <= y <= 416 and not is_skin_color(*b_rgb) and not is_skin_color(*g_rgb):
                        # Exclude outer dark base shorts if unchanged below waist
                        if lum(g_rgb) < 95:
                            keep[y][x] = True
                            continue
                    if d > 26:
                        # Avoid tiny JPEG noise on bare shorts below y=418
                        if y > 422 and bc[3] > 0 and lum(b_rgb) < 60 and lum(g_rgb) < 65 and d < 42:
                            continue
                        keep[y][x] = True

                elif slot == "bottom":
                    if bc[3] > 0 and is_skin_color(*b_rgb) and is_skin_color(*g_rgb) and d < 30:
                        continue
                    # Preserve dark skirt/shorts pixels overlapping base shorts (y=395..468)
                    if bc[3] > 0 and 395 <= y <= 468 and lum(b_rgb) < 65 and lum(g_rgb) < 90:
                        keep[y][x] = True
                        continue
                    if d > 26:
                        keep[y][x] = True

                elif slot == "footwear":
                    if y < 480:
                        continue
                    if bc[3] > 0 and is_skin_color(*b_rgb) and is_skin_color(*g_rgb) and d < 30:
                        continue
                    if d > 24:
                        keep[y][x] = True
                    elif bc[3] > 0 and y >= 520 and lum(g_rgb) < 75 and not is_skin_color(*g_rgb):
                        keep[y][x] = True

    # Pass 2: Pull in adjacent crisp dark outlines (up to 4px in 1200x675 = ~1 runtime px)
    outline_add = []
    for y in range(2, TH - 2):
        for x in range(2, TW - 2):
            if keep[y][x]:
                continue
            gc = gpx[x, y]
            if gc[3] == 0 or not is_outline_color(*gc[:3]):
                continue
            # For tops/bottoms/hair don't pull outline across the bald face/legs skin
            if slot == "headwear" and y > 265:
                continue
            found = False
            for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2), (-4, 0), (4, 0), (0, -4), (0, 4)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < TW and 0 <= ny < TH and keep[ny][nx]:
                    found = True
                    break
            if found:
                # For hair, avoid pulling body leg outline near chin/neck when far from hair body
                if slot == "hair" and y > 290 and bpx[x, y][3] > 0 and is_outline_color(*bpx[x, y][:3]):
                    continue
                outline_add.append((x, y))
    for x, y in outline_add:
        keep[y][x] = True

    # Build isolated 1200x675 RGBA layer
    iso = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    ipx = iso.load()
    for y in range(TH):
        for x in range(TW):
            if keep[y][x]:
                ipx[x, y] = gpx[x, y]

    # Convert each of 3 panels to 96x128 & clean orphans
    d_rt = clean_orphans(panel_to_rt(iso, 0), 1)
    r_rt = clean_orphans(panel_to_rt(iso, 1), 1)
    u_rt = clean_orphans(panel_to_rt(iso, 2), 1)

    if slot == "bottom" and item_id in ("bottom_red_tartan_skirt", "bottom_black_tiered_skirt"):
        # Clip any stray leg-outline pixel below mini skirt hem
        y_cut = 97 if item_id == "bottom_black_tiered_skirt" else 95
        for im_b in (d_rt, r_rt, u_rt):
            bpx2 = im_b.load()
            for yy in range(y_cut, FH):
                for xx in range(FW):
                    bpx2[xx, yy] = (0, 0, 0, 0)
    if slot != "hair":
        l_rt = flip_h(r_rt)
        return {slot: [d_rt, l_rt, r_rt, u_rt]}

    # Hair: smart split into hair_front (z=70 over eyes/face) & hair_back (z=10 behind body; z=65 on UP!)
    hf_d, hb_d = _split_hair_down(d_rt)
    hf_r, hb_r = _split_hair_right(r_rt)
    hf_l, hb_l = flip_h(hf_r), flip_h(hb_r)
    # UP (back view): 100% FULL hair on hair_back (z=65 above torso/jacket), empty hair_front!
    hb_u = u_rt.copy()
    hf_u = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    return {
        "hair_front": [hf_d, hf_l, hf_r, hf_u],
        "hair_back": [hb_d, hb_l, hb_r, hb_u],
    }


def _split_hair_down(im: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """DOWN: bangs/crown/cheek locks -> hair_front; long drape behind shoulders -> hair_back."""
    front = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    back = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    src = im.load()
    fpx = front.load()
    bpx = back.load()
    for y in range(FH):
        for x in range(FW):
            c = src[x, y]
            if c[3] == 0:
                continue
            # Everything above chin/shoulder line (y <= 56) sits cleanly OVER face/eyes
            if y <= 55:
                fpx[x, y] = c
            elif y <= 63:
                # Upper shoulder transitions: keep inner cheek strands on front, outer behind
                if 36 <= x <= 60:
                    fpx[x, y] = c
                else:
                    bpx[x, y] = c
            else:
                # Below shoulders (y > 63): drape behind torso/jacket so tops show cleanly!
                bpx[x, y] = c
    return front, back


def _split_hair_right(im: Image.Image) -> Tuple[Image.Image, Image.Image]:
    """RIGHT profile: front bangs/side lock -> hair_front; ponytail/back drape -> hair_back."""
    front = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    back = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    src = im.load()
    fpx = front.load()
    bpx = back.load()
    for y in range(FH):
        for x in range(FW):
            c = src[x, y]
            if c[3] == 0:
                continue
            # ONLY hair hanging below chin/shoulders (y > 57) goes behind body (z=10).
            # ALL head hair (y <= 57) stays on hair_front (z=70) to cover the back skull & ear!
            if y > 57:
                bpx[x, y] = c
            else:
                fpx[x, y] = c
    return front, back


# ---------------------------------------------------------------------------
# 3. Hand-Pixelled TRUE 4-Direction Eyes (2-Layer Tintable) & Mouths
# ---------------------------------------------------------------------------

def _draw_pixels(im: Image.Image, pts: List[Tuple[int, int, RGBA]]) -> None:
    px = im.load()
    for x, y, c in pts:
        if 0 <= x < im.width and 0 <= y < im.height:
            px[x, y] = c


def build_eye_4dir(style: str) -> Tuple[List[Image.Image], List[Image.Image]]:
    """
    Returns (eyes_base_frames, eyes_iris_frames) for [DOWN, LEFT, RIGHT, UP].
    - DOWN: 2 expressive anime eyes (L x=39..44, R x=52..57, y=41..47)
    - RIGHT: 1 TRUE side-profile forward-facing eye (x=57..62, y=41..47)
    - LEFT: mirrored RIGHT
    - UP: blank (alpha=0)
    """
    LASH = (18, 12, 24, 255)
    LASH_SOFT = (46, 36, 56, 255)
    SCLERA = (248, 246, 255, 255)
    SHINE = (255, 255, 255, 255)
    # Greyscale iris ramp tinted by runtime eye_color hex
    IRIS_DK = (110, 110, 120, 255)
    IRIS_MD = (205, 205, 212, 255)
    IRIS_LT = (255, 255, 255, 255)

    base_d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    iris_d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    base_r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    iris_r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))

    def front_eye(cx: int, is_right: bool) -> None:
        # x range width 6: cx..cx+5 (L: 39..44, R: 51..56)
        bpts: List[Tuple[int, int, RGBA]] = []
        ipts: List[Tuple[int, int, RGBA]] = []
        if style == "eyes_happy_closed":
            arc = [(0, 44), (1, 43), (2, 42), (3, 42), (4, 43), (5, 44)]
            for dx, y in arc:
                bpts.append((cx + dx, y, LASH))
                bpts.append((cx + dx, y + 1, LASH_SOFT))
        elif style == "eyes_sleepy_lidded":
            # Heavy upper lid + narrow cool iris
            for dx in range(6):
                bpts.append((cx + dx, 42, LASH))
                bpts.append((cx + dx, 43, LASH))
            for dx in (0, 5):
                bpts.append((cx + dx, 44, SCLERA))
                bpts.append((cx + dx, 45, SCLERA))
            for dx in (1, 2, 3, 4):
                ipts.append((cx + dx, 44, IRIS_DK))
                ipts.append((cx + dx, 45, IRIS_MD))
                ipts.append((cx + dx, 46, IRIS_LT))
                bpts.append((cx + dx, 46, SCLERA if dx in (1, 4) else LASH_SOFT))
            bpts.append((cx + (2 if not is_right else 1), 44, SHINE))
        elif style == "eyes_vkei_sharp":
            wing = 5 if is_right else 0
            bpts.append((cx + (6 if is_right else -1), 41, LASH))
            for dx in range(6):
                bpts.append((cx + dx, 41, LASH))
                bpts.append((cx + dx, 42, LASH if dx in (0, 1, 2, 3, 4, 5) else LASH_SOFT))
            for y in range(43, 47):
                bpts.append((cx, y, SCLERA))
                bpts.append((cx + 5, y, SCLERA))
                for dx in (1, 2, 3, 4):
                    col = IRIS_DK if y == 43 else (IRIS_MD if y in (44, 45) else IRIS_LT)
                    ipts.append((cx + dx, y, col))
            bpts.append((cx + (1 if not is_right else 2), 43, SHINE))
            bpts.append((cx + (4 if not is_right else 3), 45, SHINE))
            for dx in (1, 2, 3, 4):
                bpts.append((cx + dx, 47, LASH_SOFT))
            # Sharp eyeliner wing at outer corner
            bpts.append((cx + wing + (1 if is_right else -1), 42, LASH))
        elif style == "eyes_goth_cat":
            bpts.append((cx + (6 if is_right else -1), 40, LASH))
            bpts.append((cx + (5 if is_right else 0), 41, LASH))
            for dx in range(6):
                bpts.append((cx + dx, 42, LASH))
            bpts.append((cx + (0 if is_right else 5), 41, LASH_SOFT))
            for y in range(43, 47):
                bpts.append((cx, y, SCLERA))
                bpts.append((cx + 5, y, SCLERA))
                for dx in (1, 2, 3, 4):
                    ipts.append((cx + dx, y, IRIS_DK if y == 43 else (IRIS_MD if y < 46 else IRIS_LT)))
            bpts.append((cx + 2, 43, SHINE))
            bpts.append((cx + 3, 45, SHINE))
            for dx in (1, 2, 3, 4):
                bpts.append((cx + dx, 47, LASH))
        else:  # eyes_round_anime / eyes_starry_wide
            for dx in (1, 2, 3, 4):
                bpts.append((cx + dx, 40, LASH))
            for dx in range(6):
                bpts.append((cx + dx, 41, LASH))
            for y in range(42, 47):
                bpts.append((cx, y, SCLERA))
                bpts.append((cx + 5, y, SCLERA))
                for dx in (1, 2, 3, 4):
                    col = IRIS_DK if y == 42 else (IRIS_MD if y in (43, 44) else IRIS_LT)
                    ipts.append((cx + dx, y, col))
            for dx in (1, 2, 3, 4):
                bpts.append((cx + dx, 47, LASH_SOFT))
            # Sparkling anime highlights
            bpts.append((cx + 1, 43, SHINE))
            bpts.append((cx + 2, 43, SHINE))
            if style == "eyes_starry_wide":
                bpts.append((cx + 3, 45, SHINE))
                bpts.append((cx + 2, 45, SHINE))
                bpts.append((cx + 1, 42, SHINE))
            else:
                bpts.append((cx + 4, 46, SHINE))
        _draw_pixels(base_d, bpts)
        _draw_pixels(iris_d, ipts)

    front_eye(39, False)
    front_eye(52, True) # exact symmetry around head center x=48 (39..44 & 52..57)

    # RIGHT side-profile: SINGLE crisp eye placed cleanly on cheek x=54..58 (3px margin from outline at x=62!)
    rx = 54
    rb: List[Tuple[int, int, RGBA]] = []
    ri: List[Tuple[int, int, RGBA]] = []
    if style == "eyes_happy_closed":
        for dx, y in [(0, 44), (1, 43), (2, 42), (3, 42), (4, 43)]:
            rb.append((rx + dx, y, LASH))
            rb.append((rx + dx, y + 1, LASH_SOFT))
    elif style == "eyes_sleepy_lidded":
        for dx in range(5):
            rb.append((rx + dx, 42, LASH))
            rb.append((rx + dx, 43, LASH))
        rb.extend([(rx, 44, SCLERA), (rx, 45, SCLERA)])
        for dx in (1, 2, 3):
            ri.append((rx + dx, 44, IRIS_DK))
            ri.append((rx + dx, 45, IRIS_MD))
            ri.append((rx + dx, 46, IRIS_LT))
        rb.extend([(rx + 4, 44, SCLERA), (rx + 4, 45, SCLERA), (rx + 3, 44, SHINE)])
    else:
        top_y = 41 if style not in ("eyes_round_anime", "eyes_starry_wide") else 40
        for dx in range(5):
            rb.append((rx + dx, top_y + 1, LASH))
        rb.append((rx, top_y, LASH))  # swept-back lash corner
        if style in ("eyes_vkei_sharp", "eyes_goth_cat"):
            rb.append((rx - 1, top_y, LASH))
        for y in range(top_y + 2, 47):
            rb.append((rx, y, SCLERA))
            rb.append((rx + 4, y, SCLERA))
            for dx in (1, 2, 3):
                col = IRIS_DK if y == top_y + 2 else (IRIS_MD if y <= 44 else IRIS_LT)
                ri.append((rx + dx, y, col))
        for dx in (1, 2, 3):
            rb.append((rx + dx, 47, LASH_SOFT))
        rb.append((rx + 3, top_y + 3, SHINE))
        if style == "eyes_starry_wide":
            rb.append((rx + 2, 45, SHINE))
    _draw_pixels(base_r, rb)
    _draw_pixels(iris_r, ri)

    empty = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    return (
        [base_d, flip_h(base_r), base_r, empty.copy()],
        [iris_d, flip_h(iris_r), iris_r, empty.copy()],
    )


def build_mouth_4dir(style: str) -> List[Image.Image]:
    LINE = (62, 34, 42, 255)
    SOFT = (165, 92, 98, 255)
    FANG = (252, 248, 255, 255)
    md = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    mr = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    dpts: List[Tuple[int, int, RGBA]] = []
    rpts: List[Tuple[int, int, RGBA]] = []

    if style == "mouth_neutral":
        dpts = [(46, 52, LINE), (47, 52, LINE), (48, 52, LINE), (49, 52, LINE), (50, 52, LINE)]
        rpts = [(57, 52, LINE), (58, 52, LINE), (59, 52, LINE)]
    elif style == "mouth_punk_smirk":
        dpts = [(46, 52, LINE), (47, 52, LINE), (48, 52, LINE), (49, 51, LINE), (50, 50, LINE)]
        rpts = [(56, 51, LINE), (57, 52, LINE), (58, 52, LINE), (59, 52, LINE)]
    elif style == "mouth_cat_w":
        dpts = [(45, 51, LINE), (46, 52, LINE), (47, 51, LINE), (48, 51, LINE), (49, 52, LINE), (50, 51, LINE)]
        rpts = [(56, 51, LINE), (57, 52, LINE), (58, 51, LINE), (59, 52, LINE)]
    elif style == "mouth_grumpy_pout":
        dpts = [(46, 52, LINE), (47, 51, LINE), (48, 51, LINE), (49, 52, LINE), (50, 52, LINE), (47, 53, SOFT), (48, 53, SOFT), (49, 53, SOFT)]
        rpts = [(57, 52, LINE), (58, 51, LINE), (59, 51, LINE), (58, 53, SOFT)]
    elif style == "mouth_surprised_o":
        dpts = [(47, 51, LINE), (48, 51, LINE), (49, 51, LINE), (46, 52, LINE), (47, 52, SOFT), (48, 52, SOFT), (49, 52, SOFT), (50, 52, LINE), (47, 53, LINE), (48, 53, LINE), (49, 53, LINE)]
        rpts = [(58, 51, LINE), (59, 51, LINE), (57, 52, LINE), (58, 52, SOFT), (59, 52, LINE), (58, 53, LINE), (59, 53, LINE)]
    elif style == "mouth_vampire_fang":
        dpts = [(46, 52, LINE), (47, 52, LINE), (48, 52, LINE), (49, 52, LINE), (50, 51, LINE), (49, 53, FANG)]
        rpts = [(57, 52, LINE), (58, 52, LINE), (59, 52, LINE), (58, 53, FANG)]

    _draw_pixels(md, dpts)
    _draw_pixels(mr, rpts)
    empty = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    return [md, flip_h(mr), mr, empty]


# ---------------------------------------------------------------------------
# 4. Anatomically-Fitted 4-Dir Builders for Remaining Items (Drop-in AI Queue)
# ---------------------------------------------------------------------------

def extract_palette(im: Image.Image, n: int = 4) -> List[RGBA]:
    """Return top n non-outline opaque colors sorted dark->light."""
    cnt = Counter()
    for p in im.get_flattened_data():
        if p[3] > 200 and not is_outline_color(p[0], p[1], p[2]):
            q = ((p[0] // 8) * 8, (p[1] // 8) * 8, (p[2] // 8) * 8, 255)
            cnt[q] += 1
    if not cnt:
        return [(48, 44, 56, 255), (72, 68, 82, 255), (108, 102, 120, 255)]
    top = [c for c, _ in cnt.most_common(n)]
    top.sort(key=lambda c: lum(c[:3]))
    return top


def fit_front_to_box(src_path: Path, box: Tuple[int, int, int, int], preserve_aspect: bool = False) -> Image.Image:
    """Fit cropped source_v3 PNG sharply into a 96x128 frame target box (x0, y0, x1, y1)."""
    im = crop_content(Image.open(src_path).convert("RGBA"))
    x0, y0, x1, y1 = box
    tw, th = x1 - x0, y1 - y0
    if preserve_aspect:
        s = min(tw / im.width, th / im.height)
        nw, nh = max(1, int(round(im.width * s))), max(1, int(round(im.height * s)))
    else:
        nw, nh = max(1, tw), max(1, th)
    res = im.resize((nw, nh), Image.Resampling.NEAREST)
    # Harden alpha to crisp 0/255
    px = res.load()
    for y in range(nh):
        for x in range(nw):
            px[x, y] = (px[x, y][0], px[x, y][1], px[x, y][2], 255 if px[x, y][3] >= 128 else 0)
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    ox = x0 + (tw - nw) // 2
    oy = y0 + (th - nh) // 2
    paste_over(canvas, res, (ox, oy))
    return canvas


def build_mask_wrapped_view(
    template_sil: Image.Image,
    y_min: int,
    y_max: int,
    base_col: RGBA,
    shade_col: RGBA,
    hi_col: RGBA,
    accent_fn=None,
    x_min: int = 0,
    x_max: int = FW,
    expand_x: int = 0,
) -> Image.Image:
    """
    Paint a garment cleanly onto an exact canonical body/silhouette mask with
    directional shading & crisp outer black outline. No squished front prints!
    """
    src = template_sil.load()
    mask = [[False] * FW for _ in range(FH)]
    for y in range(max(0, y_min), min(FH, y_max + 1)):
        for x in range(x_min, min(FW, x_max)):
            if src[x, y][3] > 0:
                mask[y][x] = True
                if expand_x > 0 and y >= y_min + 2:
                    if x > 0 and not src[x - 1, y][3] > 0:
                        pass
    # Keep silhouette exact (no bridging empty arm-to-torso gaps into a poncho!)

    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    px = out.load()
    for y in range(FH):
        xs = [x for x in range(FW) if mask[y][x]]
        if not xs:
            continue
        lx, rx = min(xs), max(xs)
        span = max(1, rx - lx)
        for x in xs:
            t = (x - lx) / span
            if t < 0.28:
                col = shade_col
            elif t > 0.72:
                col = hi_col
            else:
                col = base_col
            if accent_fn is not None:
                ov = accent_fn(x, y, lx, rx, y_min, y_max, col)
                if ov is not None:
                    col = ov
            px[x, y] = col
    return add_crisp_outline(out, (12, 9, 16, 255))


def build_remaining_top(
    name: str,
    jacket_frames: List[Image.Image],
    blouse_frames: List[Image.Image],
    body_f: List[Image.Image],
) -> List[Image.Image]:
    src_path = SRC_V3 / "tops" / f"{name}.png"
    src_im = Image.open(src_path).convert("RGBA")
    pal = extract_palette(src_im, 4)
    dk = pal[0]
    mid = pal[min(1, len(pal) - 1)]
    hi = pal[-1]

    # Choose best fitted FRONT box matching canonical shoulders (y=58..82)
    if name == "top_vkei_belted_trench":
        d_fr = fit_front_to_box(src_path, (29, 57, 67, 102))
        y_lo, y_hi, ex = 58, 100, 1
        sil_r, sil_u = jacket_frames[2], jacket_frames[3]
    elif name == "top_goth_vest_shirt":
        d_fr = fit_front_to_box(src_path, (34, 57, 62, 81))
        y_lo, y_hi, ex = 58, 79, 0
        sil_r, sil_u = body_f[2], body_f[3]
    elif name == "top_striped_punk_knit":
        d_fr = fit_front_to_box(src_path, (30, 58, 66, 82))
        y_lo, y_hi, ex = 59, 80, 0
        sil_r, sil_u = blouse_frames[2], blouse_frames[3]
    elif name == "top_lofi_cyber_hoodie":
        d_fr = fit_front_to_box(src_path, (29, 57, 67, 83))
        y_lo, y_hi, ex = 58, 82, 1
        sil_r, sil_u = jacket_frames[2], jacket_frames[3]
    elif name == "top_grunge_chain_cardigan":
        d_fr = fit_front_to_box(src_path, (29, 57, 67, 84))
        y_lo, y_hi, ex = 58, 83, 1
        sil_r, sil_u = jacket_frames[2], jacket_frames[3]
    else:  # top_fishnet_punk_tank
        d_fr = fit_front_to_box(src_path, (30, 58, 66, 83))
        y_lo, y_hi, ex = 59, 81, 0
        sil_r, sil_u = jacket_frames[2], jacket_frames[3]

    # Garment-specific TRUE back & side-profile pattern details (NO backwards front zips!)
    if name == "top_striped_punk_knit":
        base_c, sh_c, hi_c = (28, 25, 32, 255), (18, 15, 22, 255), (44, 40, 50, 255)
        stripe = (224, 214, 198, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            return stripe if ((y - ymin) // 3) % 2 == 1 else col
    elif name == "top_lofi_cyber_hoodie":
        base_c, sh_c, hi_c = (44, 46, 62, 255), (30, 31, 44, 255), (60, 64, 86, 255)
        cyan = (36, 210, 245, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            # Folded hood collar on back/side + subtle cyan drawstring near front right edge
            if y <= ymin + 5:
                return shade_towards(col, (14, 16, 26), 0.35)
            if y == ymax - 1:
                return sh_c
            return cyan if (rx - lx < 22 and x >= rx - 2 and ymin + 5 <= y <= ymin + 11) else col
    elif name == "top_goth_vest_shirt":
        base_c, sh_c, hi_c = (26, 24, 30, 255), (16, 14, 20, 255), (46, 42, 54, 255)
        cream = (232, 226, 218, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            # Crisp white puffy sleeve cap + collar
            if y <= ymin + 3:
                return cream
            if rx - lx >= 22 and (x < lx + 6 or x > rx - 6) and y <= ymin + 9:
                return cream
            if y == ymin + 12:
                return (140, 142, 152, 255)  # back waist cinch strap
            return col
    elif name == "top_vkei_belted_trench":
        base_c, sh_c, hi_c = (32, 30, 38, 255), (19, 17, 24, 255), (50, 46, 60, 255)
        silver = (165, 172, 188, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y in (75, 76, 77):
                return (18, 16, 22, 255)
            if y == 76 and abs(x - (lx + rx) // 2) <= 1:
                return silver
            if y > 86 and abs(x - (lx + rx) // 2) == 0 and rx - lx >= 22:
                return (12, 9, 16, 255)  # back coat vent pleat
            return col
    elif name == "top_grunge_chain_cardigan":
        base_c, sh_c, hi_c = (74, 72, 58, 255), (50, 49, 39, 255), (98, 95, 78, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y >= ymax - 2:
                return sh_c
            if (x + y) % 5 == 0:
                return scale_rgb(col, 0.90)
            return col
    else:  # top_fishnet_punk_tank
        base_c, sh_c, hi_c = (36, 33, 40, 255), (22, 20, 26, 255), (56, 52, 64, 255)
        skin_net = (182, 146, 134, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            # Fishnet sleeves on wide UP view or back mesh panel
            if rx - lx >= 22 and (x < lx + 7 or x > rx - 7):
                return (22, 18, 26, 255) if (x + y) % 2 == 0 else skin_net
            if y <= ymin + 3 and rx - lx >= 22 and lx + 9 <= x <= rx - 9:
                return (22, 18, 26, 255) if (x + y) % 2 == 0 else skin_net
            return col

    r_fr = build_mask_wrapped_view(sil_r, y_lo, y_hi, base_c, sh_c, hi_c, acc, expand_x=ex)
    u_fr = build_mask_wrapped_view(sil_u, y_lo, y_hi, base_c, sh_c, hi_c, acc, expand_x=ex)
    return [d_fr, flip_h(r_fr), r_fr, u_fr]


def build_remaining_bottom(
    name: str,
    tartan_frames: List[Image.Image],
    body_f: List[Image.Image],
) -> List[Image.Image]:
    src_path = SRC_V3 / "bottoms" / f"{name}.png"
    if name == "bottom_black_tiered_skirt":
        # Reuse TRUE 3-view pleated skirt silhouette from AI-generated red tartan skirt!
        out: List[Image.Image] = []
        for d, fr in enumerate(tartan_frames):
            if d == 0:
                out.append(fit_front_to_box(src_path, (31, 74, 65, 95)))
                continue
            im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
            spx = fr.load()
            opx = im.load()
            for y in range(FH):
                for x in range(FW):
                    r, g, b, a = spx[x, y]
                    if a == 0:
                        continue
                    if is_outline_color(r, g, b):
                        opx[x, y] = (12, 10, 16, 255)
                    elif y in (81, 87, 92):
                        opx[x, y] = (14, 12, 18, 255)  # crisp gothic ruffle tier shadow
                    elif y in (82, 88):
                        opx[x, y] = (62, 58, 72, 255)  # subtle tier highlight
                    else:
                        lv = int(lum((r, g, b)) * 0.42) + 18
                        opx[x, y] = (lv, lv - 2, lv + 6, 255)
            out.append(im)
        return out

    # Pants / shorts+tights: crisp DOWN front + clean canonical RIGHT & UP legs
    d_fr = fit_front_to_box(src_path, (34, 75, 62, 118))

    if name == "bottom_cyber_bondage_pants":
        base_c, sh_c, hi_c = (32, 30, 38, 255), (18, 16, 24, 255), (50, 48, 60, 255)
        mag = (232, 48, 165, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y in (89, 104) and (x in (lx + 1, rx - 1, (lx + rx) // 2)):
                return mag
            if y == 95 and abs(x - (lx + rx) // 2) <= 2:
                return sh_c
            return col
        ex = 1
    elif name == "bottom_grunge_cargos":
        base_c, sh_c, hi_c = (62, 60, 44, 255), (42, 40, 29, 255), (84, 80, 60, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if 92 <= y <= 101 and (x <= lx + 2 or x >= rx - 2):
                return shade_towards(col, (20, 18, 12), 0.30)
            return col
        ex = 1
    elif name == "bottom_ripped_chain_jeans":
        base_c, sh_c, hi_c = (36, 36, 42, 255), (22, 22, 28, 255), (58, 58, 68, 255)
        skin = (232, 188, 162, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if 101 <= y <= 104 and abs(x - (lx + rx) // 2) <= 2:
                return skin if (y % 2 == 0) else (160, 158, 166, 255)
            return col
        ex = 0
    elif name == "bottom_ruffle_skirt_pants":
        base_c, sh_c, hi_c = (28, 26, 34, 255), (16, 15, 22, 255), (52, 48, 62, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y in (81, 86, 90):
                return (14, 12, 18, 255)
            if y in (82, 87):
                return (66, 62, 76, 255)
            return col
        ex = 1
    elif name == "bottom_striped_tights_shorts":
        base_c, sh_c, hi_c = (30, 28, 36, 255), (18, 16, 22, 255), (50, 48, 58, 255)
        white = (228, 224, 232, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y >= 89:
                return white if ((y - 89) // 3) % 2 == 0 else (28, 26, 34, 255)
            return col
        ex = 0
    else:  # bottom_dagger_tights_shorts
        base_c, sh_c, hi_c = (226, 222, 232, 255), (182, 176, 192, 255), (244, 240, 248, 255)
        shorts = (26, 24, 32, 255)
        sword = (88, 92, 112, 255)
        def acc(x, y, lx, rx, ymin, ymax, col):
            if y <= 88:
                return shorts
            if 94 <= y <= 112 and x == (lx + rx) // 2 and rx - lx < 18:
                return sword
            return col
        ex = 0

    def wrap_legs(sil: Image.Image, is_up: bool = False) -> Image.Image:
        src = sil.load()
        out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        px = out.load()
        for y in range(77, 116):
            # On UP view, exclude bare arms/hands beside the hips (x < 39 or x > 57) for y < 93!
            if is_up and y < 93:
                xs = [x for x in range(38, 59) if src[x, y][3] > 0]
            else:
                xs = [x for x in range(FW) if src[x, y][3] > 0]
            if not xs:
                continue
            # Preserve inner gap between two legs on UP view!
            spans = []
            cur = [xs[0], xs[0]]
            for x in xs[1:]:
                if x == cur[1] + 1:
                    cur[1] = x
                else:
                    spans.append(tuple(cur))
                    cur = [x, x]
            spans.append(tuple(cur))
            for lx, rx in spans:
                use_ex = ex if y >= 91 else 0
                lx2, rx2 = max(0, lx - use_ex), min(FW - 1, rx + use_ex)
                # For ruffle skirt pants, flare skirt slightly at y=79..90
                if name == "bottom_ruffle_skirt_pants" and 79 <= y <= 90:
                    lx2, rx2 = max(0, lx - 2), min(FW - 1, rx + 2)
                span = max(1, rx2 - lx2)
                for x in range(lx2, rx2 + 1):
                    t = (x - lx2) / span
                    col = shade_col if t < 0.28 else (hi_col if t > 0.72 else base_col)
                    col = acc(x, y, lx2, rx2, 77, 115, col)
                    px[x, y] = col
        return add_crisp_outline(out, (12, 9, 16, 255))

    base_col, shade_col, hi_col = base_c, sh_c, hi_c
    r_fr = wrap_legs(body_f[2], is_up=False)
    u_fr = wrap_legs(body_f[3], is_up=True)
    return [d_fr, flip_h(r_fr), r_fr, u_fr]


def build_tall_boots(platform_frames: List[Image.Image]) -> List[Image.Image]:
    """Extend AI-generated TRUE 3-view combat boots upward to mid-calf with 3 silver buckles."""
    src_path = SRC_V3 / "footwear" / "shoes_tall_buckled_boots.png"
    d_fr = fit_front_to_box(src_path, (37, 99, 59, 120))
    out = [d_fr]
    for d in (1, 2, 3):
        base = platform_frames[d].copy()
        px = base.load()
        # Extend shaft cleanly upward from y=109 up to y=99 using existing boot column width
        row_xs = [x for x in range(FW) if px[x, 111][3] > 0]
        if row_xs:
            spans = []
            cur = [row_xs[0], row_xs[0]]
            for x in row_xs[1:]:
                if x == cur[1] + 1:
                    cur[1] = x
                else:
                    spans.append(tuple(cur))
                    cur = [x, x]
            spans.append(tuple(cur))
            for y in range(99, 112):
                for lx, rx in spans:
                    for x in range(lx, rx + 1):
                        if x == lx or x == rx or y == 99:
                            px[x, y] = (12, 9, 16, 255)
                        elif y in (102, 106, 110):
                            px[x, y] = (172, 176, 190, 255) if x in (lx + 2, rx - 2) else (46, 42, 54, 255)
                        else:
                            px[x, y] = (32, 29, 38, 255) if x < (lx + rx) // 2 else (44, 40, 52, 255)
        out.append(base)
    return out


def build_remaining_headwear(name: str) -> List[Image.Image]:
    """TRUE anatomical 4-dir headwear (single side earcup on headphones, dome beanie, lacy band)."""
    OUT = (12, 9, 16, 255)
    if name == "hat_spiked_punk_beanie":
        d = fit_front_to_box(SRC_V3 / "headwear" / f"{name}.png", (33, 20, 63, 39))
        # Build matching RIGHT/UP rounded knit beanie dome sitting snugly on head y=21..37
        def make_beanie(x0: int, x1: int, is_back: bool) -> Image.Image:
            im = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
            px = im.load()
            cx = (x0 + x1) / 2.0
            rx = (x1 - x0) / 2.0
            for y in range(20, 38):
                for x in range(x0, x1 + 1):
                    nx = (x - cx) / max(1.0, rx)
                    ny = (34 - y) / 14.0
                    if nx * nx + ny * ny <= 1.0 or (32 <= y <= 37 and abs(nx) <= 1.0):
                        if y >= 33:
                            col = (54, 50, 64, 255) if x % 2 == 0 else (34, 31, 42, 255)
                        else:
                            col = (44, 40, 54, 255) if y < 27 else (30, 27, 38, 255)
                        px[x, y] = col
            im = add_crisp_outline(im, OUT)
            px = im.load()
            # Metallic spikes/studs across cuff brim
            for sx in range(x0 + 3, x1 - 2, 5):
                px[sx, 34] = (210, 214, 228, 255)
                px[sx, 35] = (145, 148, 165, 255)
            if not is_back:
                px[int(cx), 24] = (210, 214, 228, 255)
                px[int(cx), 25] = (145, 148, 165, 255)
            return im
        r = make_beanie(33, 63, False)
        u = make_beanie(33, 63, True)
        return [d, flip_h(r), r, u]

    if name == "hat_lofi_headphones":
        d = fit_front_to_box(SRC_V3 / "headwear" / f"{name}.png", (29, 20, 67, 54))
        u = d.copy()
        # Clean slightly darker back view of headband/cups
        upx = u.load()
        for y in range(FH):
            for x in range(FW):
                if upx[x, y][3] > 0:
                    upx[x, y] = scale_rgb(upx[x, y], 0.85)
        # RIGHT profile: arched headband across crown + SINGLE glowing cyan earcup over ear (x=44, y=45)!
        r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        px = r.load()
        # Headband arc down to ear (44, 43)
        for y in range(21, 44):
            bx = 44 if y > 29 else int(48 - (y - 21) * 0.5)
            for dx in (-2, -1, 0, 1):
                px[bx + dx, y] = (46, 48, 60, 255) if dx in (-1, 0) else (24, 24, 34, 255)
        # Single circular earcup centered at (44, 46)
        for y in range(39, 54):
            for x in range(37, 52):
                dist = math.hypot(x - 44, y - 46)
                if dist <= 6.2:
                    if dist >= 4.7:
                        px[x, y] = (28, 30, 42, 255)
                    elif dist >= 3.2:
                        px[x, y] = (32, 224, 255, 255)
                    else:
                        px[x, y] = (52, 56, 72, 255)
        r = add_crisp_outline(r, OUT)
        return [d, flip_h(r), r, u]

    # hat_goth_headdress
    d = fit_front_to_box(SRC_V3 / "headwear" / f"{name}.png", (31, 18, 65, 42))
    u = d.copy()
    r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    px = r.load()
    # Narrow gothic lace band arching slightly over crown + single side bow at ear
    for x in range(41, 56):
        by = 23 + abs(x - 48) // 2
        px[x, by] = (242, 238, 248, 255) if x % 2 == 0 else (34, 30, 42, 255)
        px[x, by + 1] = (24, 20, 32, 255)
        px[x, by + 2] = (24, 20, 32, 255)
    for y in range(27, 45):
        px[46, y] = (24, 20, 32, 255)
        px[47, y] = (242, 238, 248, 255) if y % 2 == 0 else (24, 20, 32, 255)
    # Tiny side bow
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-1, 0, 1):
            if abs(dx) == 2 or dy == 0:
                px[47 + dx, 45 + dy] = (26, 22, 34, 255)
    r = add_crisp_outline(r, OUT)
    return [d, flip_h(r), r, u]


def build_gloves_4dir() -> List[Image.Image]:
    """Fingerless studded leather gloves cleanly placed on exact L/R hands."""
    OUT = (12, 9, 16, 255)
    GL = (34, 30, 42, 255)
    STUD = (206, 210, 224, 255)
    def make_hand(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
        px = im.load()
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if x in (x0, x1) or y == y0:
                    px[x, y] = OUT
                elif y == y0 + 2 and (x - x0) % 2 == 1:
                    px[x, y] = STUD
                else:
                    px[x, y] = GL
    d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    make_hand(d, 30, 82, 35, 88)
    make_hand(d, 60, 82, 65, 88)
    u = d.copy()
    r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    make_hand(r, 47, 81, 52, 87)
    return [d, flip_h(r), r, u]


def build_accessory_4dir(name: str) -> List[Image.Image]:
    """Hip-mounted cameras, collar choker, crossbody bag, shoulder parasol."""
    src_path = SRC_V3 / "accessories" / f"{name}.png"
    OUT = (12, 9, 16, 255)
    if name == "acc_padlock_cross_choker":
        d = fit_front_to_box(src_path, (41, 55, 55, 68), preserve_aspect=True)
        r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        px = r.load()
        for x in range(44, 57):
            px[x, 57] = OUT
            px[x, 58] = (34, 30, 42, 255)
            px[x, 59] = OUT
        px[55, 60] = (204, 210, 226, 255)
        px[55, 61] = (204, 210, 226, 255)
        u = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        upx = u.load()
        for x in range(42, 55):
            upx[x, 57] = OUT
            upx[x, 58] = (34, 30, 42, 255)
            upx[x, 59] = OUT
        upx[48, 58] = (200, 206, 220, 255)
        return [d, flip_h(r), r, u]

    if name in ("acc_starter_camera", "acc_pro_neon_camera"):
        cam = crop_content(Image.open(src_path).convert("RGBA"))
        small = cam.resize((15, 11), Image.Resampling.NEAREST)
        d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        draw = ImageDraw.Draw(d)
        draw.line([(40, 59), (56, 75)], fill=(36, 30, 32, 255), width=1)
        paste_over(d, small, (49, 73))
        # RIGHT: diagonal strap across side chest + slim side-view camera on hip
        r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        rdraw = ImageDraw.Draw(r)
        rdraw.line([(45, 59), (54, 75)], fill=(36, 30, 32, 255), width=1)
        side_cam = small.resize((8, 10), Image.Resampling.NEAREST)
        paste_over(r, side_cam, (51, 74))
        # UP: diagonal strap across back only
        u = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        udraw = ImageDraw.Draw(u)
        udraw.line([(56, 59), (40, 75)], fill=(36, 30, 32, 255), width=1)
        return [d, flip_h(r), r, u]

    if name == "acc_goth_star_bag":
        bag = crop_content(Image.open(src_path).convert("RGBA"))
        small = bag.resize((16, 17), Image.Resampling.NEAREST)
        d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        ImageDraw.Draw(d).line([(38, 59), (58, 76)], fill=(28, 24, 34, 255), width=1)
        paste_over(d, small, (53, 73))
        r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        ImageDraw.Draw(r).line([(45, 59), (50, 75)], fill=(28, 24, 34, 255), width=1)
        paste_over(r, small.resize((13, 15), Image.Resampling.NEAREST), (44, 73))
        u = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        ImageDraw.Draw(u).line([(58, 59), (38, 76)], fill=(28, 24, 34, 255), width=1)
        paste_over(u, flip_h(small), (28, 73))
        return [d, flip_h(r), r, u]

    # acc_goth_lace_parasol — held beside right shoulder in DOWN, tilted nicely in RIGHT/UP
    para = crop_content(Image.open(src_path).convert("RGBA"))
    small = para.resize((44, 42), Image.Resampling.NEAREST)
    d = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    paste_over(d, small, (48, 2))
    r = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    paste_over(r, small.resize((38, 38), Image.Resampling.NEAREST), (36, 2))
    u = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    paste_over(u, flip_h(small), (6, 2))
    return [d, flip_h(r), r, u]


# ---------------------------------------------------------------------------
# 5. Shared Tear-Free Joint-Rigged 4-Direction Walk Cycle (rows 0..3)
# ---------------------------------------------------------------------------

def rig_walk_row(im: Image.Image, dir_idx: int, row_idx: int, slot: str) -> Image.Image:
    """
    Apply identical anatomical joint offsets across ALL layers so garments
    stay locked to limbs with zero seam tears and far-limb shading on profile!
    Rows: 0=idle, 1=walk_a, 2=walk_b (passing +1px bob), 3=walk_c
    """
    if row_idx == 0:
        return im.copy()

    # Follow-through bounce on long hair back & hats
    is_hair_back = slot == "hair_back"
    is_face = slot in ("eyes_base", "eyes_iris", "mouth", "hair_front", "headwear")
    bob = -1 if row_idx == 2 else 0  # passing pose lifts torso/head 1px

    # For face/headwear/hair_front just apply clean vertical bob (+ tiny sway for hair_back)
    if is_face:
        out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        paste_over(out, im, (0, bob))
        return out

    if is_hair_back:
        out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        sway = 0 if row_idx == 2 else (1 if row_idx == 1 else -1)
        px = im.load()
        opx = out.load()
        for y in range(FH):
            dx = sway if y > 68 else 0
            dy = bob if y < 68 else (bob + (1 if row_idx == 2 else 0))
            for x in range(FW):
                c = px[x, y]
                if c[3] == 0:
                    continue
                nx, ny = x + dx, y + dy
                if 0 <= nx < FW and 0 <= ny < FH:
                    opx[nx, ny] = c
        return out

    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    px = im.load()
    opx = out.load()

    if dir_idx in (0, 3):  # DOWN / UP — alternating vertical leg lift + opposite arm swing
        left_stride = -2 if row_idx == 1 else (2 if row_idx == 3 else 0)
        right_stride = -left_stride
        for y in range(FH):
            for x in range(FW):
                c = px[x, y]
                if c[3] == 0:
                    continue
                dx, dy = 0, 0
                if y < 90:
                    dy = bob
                    # Slight subtle arm swing on outer sleeves/hands
                    if 68 <= y <= 89 and slot in ("body", "top", "gloves"):
                        if x < 37:
                            dy += -1 if row_idx == 1 else (1 if row_idx == 3 else 0)
                        elif x > 59:
                            dy += 1 if row_idx == 1 else (-1 if row_idx == 3 else 0)
                else:
                    # Legs split cleanly at center x=48 (preserve waist overlap at y=90..93!)
                    is_left = x < 48
                    st = left_stride if is_left else right_stride
                    # Gradually ramp stride from y=90 (0) to y=104 (full) so zero hip tear!
                    factor = min(1.0, (y - 89) / 10.0)
                    dy = bob + int(round(st * factor * 0.85))
                    # Subtle darker shading on lifted back-stepping leg for depth
                    if st < 0 and y >= 95:
                        c = scale_rgb(c, 0.88)
                nx, ny = x + dx, y + dy
                if 0 <= nx < FW and 0 <= ny < FH:
                    opx[nx, ny] = c
    else:  # LEFT (1) / RIGHT (2) — true scissoring stride + darker far limb!
        facing = 1 if dir_idx == 2 else -1
        swing = 3 if row_idx == 1 else (-3 if row_idx == 3 else 0)
        # First draw far leg (darker 0.72x) behind, then near leg in front for body/bottom/footwear!
        if slot in ("body", "bottom", "footwear"):
            # Far leg copy offset opposite to swing (only y >= 92, tapered smoothly at hip!)
            for y in range(91, FH):
                t = min(1.0, (y - 90) / 10.0)
                dx = int(round(-swing * facing * t))
                dy = -1 if (row_idx in (1, 3) and y >= 106) else 0
                for x in range(FW):
                    c = px[x, y]
                    if c[3] == 0:
                        continue
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < FW and 0 <= ny < FH:
                        opx[nx, ny] = scale_rgb(c, 0.72)
        # Main/near body & near leg on top
        for y in range(FH):
            for x in range(FW):
                c = px[x, y]
                if c[3] == 0:
                    continue
                dx, dy = 0, bob
                if y >= 91 and slot in ("body", "bottom", "footwear"):
                    t = min(1.0, (y - 90) / 10.0)
                    dx = int(round(swing * facing * t))
                    dy = 0 if row_idx != 2 else -1
                elif 68 <= y <= 88 and slot in ("body", "top", "gloves"):
                    t = min(1.0, (y - 67) / 12.0)
                    # Opposite arm swing to near leg
                    dx = int(round(-swing * 0.55 * facing * t))
                nx, ny = x + dx, y + dy
                if 0 <= nx < FW and 0 <= ny < FH:
                    opx[nx, ny] = c

    return out


def pack_4x4(dir_frames: List[Image.Image], slot: str) -> Image.Image:
    sheet = Image.new("RGBA", (FW * 4, FH * 4), (0, 0, 0, 0))
    for col in range(4):
        for row in range(4):
            fr = rig_walk_row(dir_frames[col], col, row, slot)
            paste_over(sheet, fr, (col * FW, row * FH))
    return sheet


# ---------------------------------------------------------------------------
# 6. QA Fitting Galleries
# ---------------------------------------------------------------------------

def make_checker(w: int, h: int, cell: int = 8) -> Image.Image:
    im = Image.new("RGBA", (w, h), (42, 40, 52, 255))
    draw = ImageDraw.Draw(im)
    for y in range(0, h, cell):
        for x in range(0, w, cell):
            if ((x // cell) + (y // cell)) % 2 == 0:
                draw.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(54, 52, 66, 255))
    return im


def compose_doll(app: Dict[str, str], col: int, row: int, sheets: Dict[str, Dict[str, Image.Image]]) -> Image.Image:
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    is_back = col == 3
    order = [
        ("hair_back", 65 if is_back else 10),
        ("body", 20),
        ("eyes_base", 21),
        ("eyes_iris", 22),
        ("mouth", 23),
        ("footwear", 30),
        ("bottom", 40),
        ("top", 50),
        ("gloves", 55),
        ("accessory_body", 60),
        ("hair_front", 70),
        ("headwear", 80),
    ]
    order.sort(key=lambda kv: kv[1])
    for slot, _ in order:
        if is_back and slot in ("eyes_base", "eyes_iris", "mouth"):
            continue
        item_id = app.get(slot, "")
        if not item_id:
            continue
        sh = sheets.get(slot, {}).get(item_id)
        if sh is None:
            continue
        tile = sh.crop((col * FW, row * FH, (col + 1) * FW, (row + 1) * FH))
        if slot == "eyes_iris":
            # Tint with eye color
            col_hex = app.get("eye_color", "#FF1E8E").lstrip("#")
            tr, tg, tb = int(col_hex[0:2], 16), int(col_hex[2:4], 16), int(col_hex[4:6], 16)
            tinted = tile.copy()
            tpx = tinted.load()
            for y in range(FH):
                for x in range(FW):
                    r, g, b, a = tpx[x, y]
                    if a > 0:
                        tpx[x, y] = ((r * tr) // 255, (g * tg) // 255, (b * tb) // 255, a)
            tile = tinted
        paste_over(canvas, tile)
    return canvas


def build_qa_galleries(sheets: Dict[str, Dict[str, Image.Image]], ai_extracted_dirs: Dict[str, List[Image.Image]]) -> None:
    QA_DIR.mkdir(parents=True, exist_ok=True)
    # 1. AI 13 extracted raw layers check (on checkerboard, 4 directions!)
    names = sorted(ai_extracted_dirs.keys())
    cw, ch = FW * 4, FH
    gal = Image.new("RGBA", (cw + 200, len(names) * (ch + 6) + 10), (24, 22, 32, 255))
    draw = ImageDraw.Draw(gal)
    for i, nm in enumerate(names):
        y = i * (ch + 6) + 4
        draw.text((8, y + 52), nm[:26], fill=(235, 235, 245, 255))
        chk = make_checker(cw, ch)
        frs = ai_extracted_dirs[nm]
        for c in range(4):
            paste_over(chk, frs[c], (c * FW, 0))
        paste_over(gal, chk, (200, y))
    gal.save(QA_DIR / "ai_13_extracted_check.png")

    def save_turnaround_gallery(fname: str, label_apps: List[Tuple[str, Dict[str, str]]]) -> None:
        g = Image.new("RGBA", (FW * 4 + 180, len(label_apps) * (FH + 4) + 10), (28, 26, 36, 255))
        dr = ImageDraw.Draw(g)
        for i, (lbl, app) in enumerate(label_apps):
            y = i * (FH + 4) + 4
            dr.text((8, y + 52), lbl[:24], fill=(235, 235, 245, 255))
            chk = make_checker(FW * 4, FH, 12)
            for c in range(4):
                paste_over(chk, compose_doll(app, c, 0, sheets), (c * FW, 0))
            paste_over(g, chk, (180, y))
        g.save(QA_DIR / fname)

    base_app = {
        "body": "body_female_neckless_slim",
        "eyes_base": "eyes_round_anime_tintmask",
        "eyes_iris": "eyes_round_anime_tintmask",
        "eye_color": "#00E5FF",
        "mouth": "mouth_neutral",
    }

    # 2. All 8 Hairstyles on full outfit
    hair_ids = sorted(sheets["hair_back"].keys())
    save_turnaround_gallery(
        "v4_turnaround_all_hair.png",
        [
            (
                hid,
                {
                    **base_app,
                    "hair_back": hid,
                    "hair_front": hid,
                    "top": "top_fur_punk_jacket",
                    "bottom": "bottom_red_tartan_skirt",
                    "footwear": "shoes_platform_combat",
                },
            )
            for hid in hair_ids
        ],
    )

    # 3. All 8 Tops
    top_ids = sorted(sheets["top"].keys())
    save_turnaround_gallery(
        "v4_turnaround_all_tops.png",
        [(tid, {**base_app, "top": tid, "footwear": "shoes_platform_combat"}) for tid in top_ids],
    )

    # 4. All 8 Bottoms
    bot_ids = sorted(sheets["bottom"].keys())
    save_turnaround_gallery(
        "v4_turnaround_all_bottoms.png",
        [(bid, {**base_app, "bottom": bid}) for bid in bot_ids],
    )

    # 5. Shoes, Hats, Gloves, Accessories
    extras = []
    for sid in sorted(sheets["footwear"].keys()):
        extras.append((sid, {**base_app, "footwear": sid}))
    for hid in sorted(sheets["headwear"].keys()):
        extras.append((hid, {**base_app, "hair_back": "hair_hime_cut", "hair_front": "hair_hime_cut", "headwear": hid}))
    for gid in sorted(sheets["gloves"].keys()):
        extras.append((gid, {**base_app, "gloves": gid}))
    for aid in sorted(sheets["accessory_body"].keys()):
        extras.append((aid, {**base_app, "top": "top_fur_punk_jacket", "accessory_body": aid}))
    save_turnaround_gallery("v4_turnaround_extras.png", extras)

    # 6. Full 4x4 walk cycles for 4 hero outfits
    presets = [
        ("female_vkei", {
            "body": "body_female_neckless_slim", "hair_back": "hair_streaked_braids", "hair_front": "hair_streaked_braids",
            "eyes_base": "eyes_vkei_sharp_tintmask", "eyes_iris": "eyes_vkei_sharp_tintmask", "eye_color": "#FF1E8E",
            "mouth": "mouth_punk_smirk", "top": "top_fur_punk_jacket", "bottom": "bottom_red_tartan_skirt",
            "footwear": "shoes_platform_combat", "headwear": "hat_leather_newsboy", "accessory_body": "acc_starter_camera",
        }),
        ("male_vkei", {
            "body": "body_male_neckless_slim", "hair_back": "hair_vkei_wolfcut", "hair_front": "hair_vkei_wolfcut",
            "eyes_base": "eyes_sleepy_lidded_tintmask", "eyes_iris": "eyes_sleepy_lidded_tintmask", "eye_color": "#00E5FF",
            "mouth": "mouth_grumpy_pout", "top": "top_vkei_belted_trench", "bottom": "bottom_cyber_bondage_pants",
            "footwear": "shoes_tall_buckled_boots", "gloves": "gloves_fingerless_studded",
        }),
        ("goth_lolita", {
            "body": "body_female_neckless_slim", "hair_back": "hair_hime_cut", "hair_front": "hair_hime_cut",
            "eyes_base": "eyes_goth_cat_tintmask", "eyes_iris": "eyes_goth_cat_tintmask", "eye_color": "#B34DFF",
            "mouth": "mouth_vampire_fang", "top": "top_goth_lace_blouse", "bottom": "bottom_black_tiered_skirt",
            "footwear": "shoes_tall_buckled_boots", "headwear": "hat_goth_headdress",
        }),
        ("cyber_hoodie", {
            "body": "body_female_neckless_slim", "hair_back": "hair_cyber_curtain_cyan", "hair_front": "hair_cyber_curtain_cyan",
            "eyes_base": "eyes_starry_wide_tintmask", "eyes_iris": "eyes_starry_wide_tintmask", "eye_color": "#00FFCC",
            "mouth": "mouth_cat_w", "top": "top_lofi_cyber_hoodie", "bottom": "bottom_striped_tights_shorts",
            "footwear": "shoes_platform_combat", "headwear": "hat_lofi_headphones", "accessory_body": "acc_pro_neon_camera",
        }),
    ]
    wg = Image.new("RGBA", (FW * 4 * 2 + 24, FH * 4 * 2 + 56), (20, 18, 28, 255))
    wdr = ImageDraw.Draw(wg)
    # Filter presets so QA only composes new_v4 items currently in sprites/new/
    presets = [
        (nm, {k: v for k, v in app.items() if k == "eye_color" or (k in sheets and v in sheets[k])})
        for nm, app in presets
    ]
    for i, (nm, app) in enumerate(presets):
        ox = (i % 2) * (FW * 4 + 16) + 4
        oy = (i // 2) * (FH * 4 + 24) + 20
        wdr.text((ox, oy - 16), f"{nm}  (DOWN | LEFT | RIGHT | UP)", fill=(240, 220, 255, 255))
        chk = make_checker(FW * 4, FH * 4, 16)
        for row in range(4):
            for col in range(4):
                paste_over(chk, compose_doll(app, col, row, sheets), (col * FW, row * FH))
        paste_over(wg, chk, (ox, oy))
    wg.save(QA_DIR / "v4_walk_cycles.png")

    # 7. Zoomed 4x closeup of head/eyes/mouths across DOWN | LEFT | RIGHT | UP
    eye_ids = ["eyes_round_anime_tintmask", "eyes_vkei_sharp_tintmask", "eyes_goth_cat_tintmask",
               "eyes_sleepy_lidded_tintmask", "eyes_starry_wide_tintmask", "eyes_happy_closed_tintmask"]
    mouth_ids = ["mouth_neutral", "mouth_punk_smirk", "mouth_cat_w", "mouth_grumpy_pout", "mouth_surprised_o", "mouth_vampire_fang"]
    colors = ["#FF1E8E", "#00E5FF", "#B34DFF", "#FFD43B", "#39FF14", "#FF3B30"]
    eg = Image.new("RGBA", (4 * 48 * 3 + 180, len(eye_ids) * (44 * 3 + 4)), (24, 22, 32, 255))
    edr = ImageDraw.Draw(eg)
    for i, (eid, mid, colh) in enumerate(zip(eye_ids, mouth_ids, colors)):
        app = {
            "body": "body_female_neckless_slim",
            "hair_back": "hair_streaked_braids", "hair_front": "hair_streaked_braids",
            "eyes_base": eid, "eyes_iris": eid, "eye_color": colh, "mouth": mid,
        }
        y = i * (44 * 3 + 4) + 2
        edr.text((6, y + 50), f"{eid[:18]}\n{mid}", fill=(240, 240, 250, 255))
        for c in range(4):
            head = compose_doll(app, c, 0, sheets).crop((24, 20, 72, 64)).resize((48 * 3, 44 * 3), Image.Resampling.NEAREST)
            paste_over(eg, head, (180 + c * 48 * 3, y))
    eg.save(QA_DIR / "v4_eyes_mouths_closeup.png")


def save_sheet(folder: str, name: str, sheet: Image.Image) -> None:
    d = OUT_SPRITES / folder
    d.mkdir(parents=True, exist_ok=True)
    sheet.save(d / f"{name}.png")


def main() -> None:
    print("Loading canonical 3-view templates...")
    base_f_1200 = load_template_rgba(RIG_DIR / "canonical_3view_female.png")
    body_f = [
        clean_orphans(panel_to_rt(base_f_1200, 0), 1),
        flip_h(clean_orphans(panel_to_rt(base_f_1200, 1), 1)),
        clean_orphans(panel_to_rt(base_f_1200, 1), 1),
        clean_orphans(panel_to_rt(base_f_1200, 2), 1),
    ]
    body_m = make_male_body_frames(body_f)

    sheets: Dict[str, Dict[str, Image.Image]] = {
        "body": {}, "hair_back": {}, "hair_front": {}, "eyes_base": {}, "eyes_iris": {},
        "mouth": {}, "footwear": {}, "bottom": {}, "top": {}, "gloves": {},
        "accessory_body": {}, "headwear": {},
    }
    ai_extracted_dirs: Dict[str, List[Image.Image]] = {}

    # Save bodies
    sheets["body"]["body_female_neckless_slim"] = pack_4x4(body_f, "body")
    sheets["body"]["body_male_neckless_slim"] = pack_4x4(body_m, "body")
    save_sheet("bodies", "body_female_neckless_slim", sheets["body"]["body_female_neckless_slim"])
    save_sheet("bodies", "body_male_neckless_slim", sheets["body"]["body_male_neckless_slim"])
    print("Saved 2 true 4-dir bodies.")

    # Save hand-pixelled 4-dir eyes & mouths
    eye_styles = [
        "eyes_round_anime", "eyes_vkei_sharp", "eyes_goth_cat",
        "eyes_sleepy_lidded", "eyes_starry_wide", "eyes_happy_closed",
    ]
    for es in eye_styles:
        b_frs, i_frs = build_eye_4dir(es)
        # Shift eyes +2px downward so upper lashes & highlights shine cleanly below every hair's bangs
        def _shift_y(frs, dy):
            res = []
            for f in frs:
                o = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
                paste_over(o, f, (0, dy))
                res.append(o)
            return res
        b_sh = pack_4x4(_shift_y(b_frs, 2), "eyes_base")
        i_sh = pack_4x4(_shift_y(i_frs, 2), "eyes_iris")
        sheets["eyes_base"][f"{es}_tintmask"] = b_sh
        sheets["eyes_iris"][f"{es}_tintmask"] = i_sh
        save_sheet("eyes_base", f"{es}_tintmask", b_sh)
        save_sheet("eyes_iris", f"{es}_tintmask", i_sh)
        # Keep merged eyes/ tintmask compatibility copy
        merged = b_sh.copy()
        paste_over(merged, i_sh)
        save_sheet("eyes", f"{es}_tintmask", merged)

    # Also build preset colored eyes (amber, crimson, cyan, magenta, silver, violet)
    preset_colors = {
        "eyes_preset_amber": "#FFB020",
        "eyes_preset_crimson": "#FF2A55",
        "eyes_preset_cyan": "#00E5FF",
        "eyes_preset_magenta": "#FF1E8E",
        "eyes_preset_silver": "#D6DCE8",
        "eyes_preset_violet": "#B34DFF",
    }
    for pname, hex_c in preset_colors.items():
        b_sh = sheets["eyes_base"]["eyes_round_anime_tintmask"].copy()
        i_sh = sheets["eyes_iris"]["eyes_round_anime_tintmask"].copy()
        tr, tg, tb = int(hex_c[1:3], 16), int(hex_c[3:5], 16), int(hex_c[5:7], 16)
        ipx = i_sh.load()
        for y in range(i_sh.height):
            for x in range(i_sh.width):
                r, g, b, a = ipx[x, y]
                if a > 0:
                    ipx[x, y] = ((r * tr) // 255, (g * tg) // 255, (b * tb) // 255, a)
        paste_over(b_sh, i_sh)
        save_sheet("eyes", pname, b_sh)

    mouth_styles = [
        "mouth_neutral", "mouth_punk_smirk", "mouth_cat_w",
        "mouth_grumpy_pout", "mouth_surprised_o", "mouth_vampire_fang",
    ]
    for ms in mouth_styles:
        m_frs = build_mouth_4dir(ms)
        m_shifted = []
        for mf in m_frs:
            mo = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
            paste_over(mo, mf, (0, 1))
            m_shifted.append(mo)
        m_sh = pack_4x4(m_shifted, "mouth")
        sheets["mouth"][ms] = m_sh
        save_sheet("mouths", ms, m_sh)
    print("Saved 6 tintable eyes + 6 presets + 6 mouths (true single profile eye/mouth).")

    # Extract ALL 13 AI-generated 3-view sheets
    # Auto-discover every AI 3-view JPG placed in tools/art_pipeline/v4_rig/generated/new/.
    # Items without a JPG there are NOT written into sprites/new/ (kept safely in legacy_ref/).
    ai_items = {
        "hair": [
            "hair_streaked_braids", "hair_hime_cut", "hair_vkei_wolfcut", "hair_goth_updo",
            "hair_vkei_spiky_emo", "hair_punk_crimson_mullet", "hair_cyber_curtain_cyan", "hair_ash_half_ponytail",
        ],
        "top": [
            "top_fur_punk_jacket", "top_goth_lace_blouse",
            "top_fishnet_punk_tank", "top_goth_vest_shirt", "top_grunge_chain_cardigan",
            "top_lofi_cyber_hoodie", "top_striped_punk_knit", "top_vkei_belted_trench",
        ],
        "bottom": [
            "bottom_red_tartan_skirt",
            "bottom_black_tiered_skirt", "bottom_cyber_bondage_pants", "bottom_dagger_tights_shorts",
            "bottom_grunge_cargos", "bottom_ripped_chain_jeans", "bottom_ruffle_skirt_pants",
            "bottom_striped_tights_shorts",
        ],
        "footwear": ["shoes_platform_combat", "shoes_tall_buckled_boots"],
        "headwear": ["hat_leather_newsboy", "hat_goth_headdress", "hat_lofi_headphones", "hat_spiked_punk_beanie"],
        "gloves": ["gloves_fingerless_studded"],
        "accessory_body": [
            "acc_goth_lace_parasol", "acc_goth_star_bag", "acc_padlock_cross_choker",
            "acc_pro_neon_camera", "acc_starter_camera",
        ],
    }
    raw_dir_cache: Dict[str, List[Image.Image]] = {}
    for slot, ids in ai_items.items():
        for iid in ids:
            jp = GEN_DIR / f"{iid}.jpg"
            if not jp.exists():
                print(f"  WARN missing generated sheet: {jp}")
                continue
            print(f"Extracting AI 3-view: {slot}/{iid}...")
            gen_rgba = key_generated_sheet(jp)
            layers = extract_ai_item(gen_rgba, base_f_1200, slot, iid)
            for lkey, frs in layers.items():
                folder = {
                    "hair_back": "hair_back", "hair_front": "hair_front",
                    "top": "tops", "bottom": "bottoms",
                    "footwear": "footwear", "headwear": "headwear",
                    "gloves": "gloves", "accessory_body": "accessories",
                }[lkey]
                sh = pack_4x4(frs, lkey)
                sheets[lkey][iid] = sh
                save_sheet(folder, iid, sh)
                raw_dir_cache[f"{lkey}:{iid}"] = frs
            if slot == "hair":
                # Combined hair preview for QA & legacy folder
                comb = []
                for c in range(4):
                    tmp = layers["hair_back"][c].copy()
                    paste_over(tmp, layers["hair_front"][c])
                    comb.append(tmp)
                ai_extracted_dirs[iid] = comb
                save_sheet("hair", iid, pack_4x4(comb, "hair_front"))
            else:
                ai_extracted_dirs[iid] = layers[slot]

    # NEVER mix un-regenerated legacy items into sprites/new/!
    # Legacy reference PNGs remain safely untouched in sprites/legacy_ref/ (.gdignore).
    for ph in ("gloves", "accessories"):
        phd = OUT_SPRITES / ph
        phd.mkdir(parents=True, exist_ok=True)
        if not any(f.suffix == ".png" for f in phd.iterdir()):
            (phd / ".gitkeep").write_text("")
    print(f"Extracted {len(ai_extracted_dirs)} brand-new AI 3-view items strictly into {OUT_SPRITES}")
    print("Legacy items were NOT mixed in (safe in game/assets/paper_doll/sprites/legacy_ref/).")
    if CATALOG_PATH.exists():
        cat = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
        cat["meta"]["version"] = "4.0"
        cat["meta"]["sprite_frame_size"] = {"width": FW, "height": FH}
        cat["meta"]["anchor_point"] = {"x": F_CX, "y": F_GROUND_Y}
        CATALOG_PATH.write_text(json.dumps(cat, indent=2) + "\n", encoding="utf-8")
    print("Building QA fitting galleries (NEW ONLY)...")
    build_qa_galleries(sheets, ai_extracted_dirs)
    print(f"DONE! Galleries saved to {QA_DIR}")
    return

    # --- Legacy fallback builders kept below ONLY for reference ---
    jacket_frs = raw_dir_cache["top:top_fur_punk_jacket"]
    blouse_frs = raw_dir_cache["top:top_goth_lace_blouse"]
    tartan_frs = raw_dir_cache["bottom:bottom_red_tartan_skirt"]
    plat_frs = raw_dir_cache["footwear:shoes_platform_combat"]

    remaining_tops = [
        "top_fishnet_punk_tank", "top_goth_vest_shirt", "top_grunge_chain_cardigan",
        "top_lofi_cyber_hoodie", "top_striped_punk_knit", "top_vkei_belted_trench",
    ]
    for tid in remaining_tops:
        frs = build_remaining_top(tid, jacket_frs, blouse_frs, body_f)
        sh = pack_4x4(frs, "top")
        sheets["top"][tid] = sh
        save_sheet("tops", tid, sh)

    remaining_bottoms = [
        "bottom_black_tiered_skirt", "bottom_cyber_bondage_pants", "bottom_dagger_tights_shorts",
        "bottom_grunge_cargos", "bottom_ripped_chain_jeans", "bottom_ruffle_skirt_pants",
        "bottom_striped_tights_shorts",
    ]
    for bid in remaining_bottoms:
        frs = build_remaining_bottom(bid, tartan_frs, body_f)
        sh = pack_4x4(frs, "bottom")
        sheets["bottom"][bid] = sh
        save_sheet("bottoms", bid, sh)

    tall_frs = build_tall_boots(plat_frs)
    sheets["footwear"]["shoes_tall_buckled_boots"] = pack_4x4(tall_frs, "footwear")
    save_sheet("footwear", "shoes_tall_buckled_boots", sheets["footwear"]["shoes_tall_buckled_boots"])

    for hid in ["hat_goth_headdress", "hat_lofi_headphones", "hat_spiked_punk_beanie"]:
        frs = build_remaining_headwear(hid)
        sh = pack_4x4(frs, "headwear")
        sheets["headwear"][hid] = sh
        save_sheet("headwear", hid, sh)

    gl_frs = build_gloves_4dir()
    sheets["gloves"]["gloves_fingerless_studded"] = pack_4x4(gl_frs, "gloves")
    save_sheet("gloves", "gloves_fingerless_studded", sheets["gloves"]["gloves_fingerless_studded"])

    for aid in [
        "acc_goth_lace_parasol", "acc_goth_star_bag", "acc_padlock_cross_choker",
        "acc_pro_neon_camera", "acc_starter_camera",
    ]:
        frs = build_accessory_4dir(aid)
        sh = pack_4x4(frs, "accessory_body")
        sheets["accessory_body"][aid] = sh
        save_sheet("accessories", aid, sh)

    # Update wardrobe_catalog.json metadata to reflect v4 96x128 4-dir sheets
    if CATALOG_PATH.exists():
        cat = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
        cat["meta"]["version"] = "4.0"
        cat["meta"]["sprite_frame_size"] = {"width": FW, "height": FH}
        cat["meta"]["anchor_point"] = {"x": F_CX, "y": F_GROUND_Y}
        cat["meta"]["rig_note"] = (
            "True 4-dir AI turnarounds for all 8 hair + 5 core items; "
            "hand-pixelled profile eyes/mouths; anatomically-fitted 4-dir "
            "layers + tear-free joint-rigged walk cycles."
        )
        CATALOG_PATH.write_text(json.dumps(cat, indent=2) + "\n", encoding="utf-8")

    # Build all visual QA galleries
    print("Building QA fitting galleries...")
    build_qa_galleries(sheets, ai_extracted_dirs)
    print(f"DONE! Galleries saved to {QA_DIR}")


if __name__ == "__main__":
    main()
