#!/usr/bin/env python3
"""
Neon Bosphorus — Hand-crafted Pixel-Art UI & Desktop Icon Pack
Uses pixel-art-studio (scripts/pixelstudio.py) to draw crisp, shaded,
selective-outlined pixel assets matching Dilay's 5 reference images:
  - image.png   : midnight navy-indigo halftone RPG bag screen, warm gold-edged tabs, pixel items
  - image_2.png : sakura-pink crescent moon, cherry blossom clusters, hanging star charms, violet ribbons
  - image_3.png : Y2K lavender / sakura-pink / periwinkle blue 32x32 desktop icons
  - image_4.png : hot-pink CRT monitor window chrome + scanline atmosphere
  - image_5.png : cozy scrapbook journal icons, silhouettes, pixel hearts & edit badges
"""
import math
import os
import random
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, ".agents", "skills", "pixel-art-studio", "scripts"))

from PIL import Image, ImageDraw
from pixelstudio import Sprite

OUT_ITEMS = os.path.join(ROOT, "game", "assets", "ui", "items")
OUT_ICONS = os.path.join(ROOT, "game", "assets", "ui", "icons")
OUT_DESK = os.path.join(ROOT, "game", "assets", "ui", "desktop")
OUT_BG = os.path.join(ROOT, "game", "assets", "ui", "bg")
QA_DIR = os.path.join(ROOT, "qa_output", "ui_assets_preview")

for d in (OUT_ITEMS, OUT_ICONS, OUT_DESK, OUT_BG, QA_DIR):
    os.makedirs(d, exist_ok=True)

# ---------------------------------------------------------------------------
# Master Palette (sampled from Dilay's 5 refs)
# ---------------------------------------------------------------------------
INK = "#0c0819"
NAVY_DEEP = "#0f0d24"
NAVY = "#171433"
PLUM = "#241a42"
VIOLET_DARK = "#352459"
VIOLET = "#553985"
VIOLET_LT = "#8462bd"
LILAC = "#c4a8ff"
LILAC_HI = "#ecdfff"

PINK_DARK = "#9e1c5d"
PINK = "#ff3c8c"
PINK_MID = "#ff68ad"
SAKURA = "#ffa6cf"
SAKURA_HI = "#ffe0ef"

CYAN_DARK = "#1a7d9e"
CYAN = "#45f0ff"
CYAN_HI = "#bdfaff"
BLUE = "#4b7bff"
BLUE_DK = "#253e99"

GOLD_DK = "#9e5c1f"
GOLD = "#ffd166"
GOLD_HI = "#fff0b0"
MINT = "#5ef2b3"
MINT_DK = "#1f8c68"
RED_TEA = "#d9304f"
RED_TEA_HI = "#ff7888"
BROWN_DK = "#5e3319"
BROWN = "#a8642d"
BROWN_LT = "#e0a25c"
CREAM = "#fff5f7"
WHITE = "#ffffff"


def save_icon(s: Sprite, path: str, out_outline: str | None = INK) -> Image.Image:
    if out_outline:
        s.outline(out_outline, where="outside")
    s.save_png(path)
    return Image.open(path).convert("RGBA")


def px_grid(w: int, h: int, rows: list[str], legend: dict[str, str]) -> Sprite:
    s = Sprite(w, h)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in legend and x < w and y < h:
                s.px(x, y, legend[ch])
    return s


# ---------------------------------------------------------------------------
# 1. INVENTORY ITEM ICONS (16x16 with crisp outlines!)
# ---------------------------------------------------------------------------
def build_items() -> dict[str, Image.Image]:
    imgs = {}

    # Simit (sesame braided Turkish bagel ring)
    s = Sprite(16, 16)
    s.circle(7, 8, 5, BROWN_DK, fill=True)
    s.circle(7, 7, 5, BROWN, fill=True)
    s.circle(7, 7, 4, BROWN_LT, fill=True)
    s.circle(7, 7, 2, None, fill=True)
    # Twist notches & sesame dots
    for cx, cy in [(4, 5), (7, 3), (10, 5), (11, 8), (9, 11), (6, 11), (3, 8)]:
        s.px(cx, cy, BROWN_DK)
    for cx, cy in [(5, 4), (8, 4), (11, 6), (10, 10), (7, 12), (4, 10), (4, 6), (9, 3)]:
        s.px(cx, cy, GOLD_HI)
    s.circle(7, 8, 1, None, fill=True)
    imgs["item_simit"] = save_icon(s, os.path.join(OUT_ITEMS, "item_simit.png"))

    # Hot Çay (tulip glass of ruby Turkish tea on mini saucer + steam)
    s = Sprite(16, 16)
    # Steam wisps
    s.px(6, 1, LILAC_HI)
    s.px(7, 2, CREAM)
    s.px(9, 1, SAKURA_HI)
    s.px(10, 2, CREAM)
    # Saucer
    s.line(3, 13, 12, 13, CREAM)
    s.line(4, 12, 11, 12, PINK_MID)
    s.line(5, 13, 10, 13, LILAC)
    # Tulip glass rim & waist
    s.rect(5, 4, 10, 5, CYAN_HI, fill=True)
    s.rect(6, 6, 9, 8, RED_TEA, fill=True)
    s.rect(5, 9, 10, 11, RED_TEA, fill=True)
    s.line(5, 6, 5, 11, CYAN_HI)
    s.line(10, 6, 10, 11, LILAC)
    s.line(6, 5, 9, 5, RED_TEA_HI)
    s.px(6, 9, RED_TEA_HI)
    s.px(6, 10, RED_TEA_HI)
    # Tiny teaspoon
    s.line(10, 3, 11, 5, GOLD)
    s.px(11, 2, GOLD_HI)
    imgs["item_cay_cup"] = save_icon(s, os.path.join(OUT_ITEMS, "item_cay_cup.png"))

    # Midnight Ramen cup with chopsticks + steam
    s = Sprite(16, 16)
    # Chopsticks
    s.line(9, 1, 13, 5, GOLD_HI)
    s.line(10, 1, 14, 4, GOLD)
    # Steam
    s.px(5, 1, CREAM)
    s.px(6, 2, LILAC_HI)
    s.px(7, 3, CREAM)
    # Cup body
    s.polygon([(3, 6), (12, 6), (11, 13), (4, 13)], CREAM, fill=True)
    s.line(4, 9, 11, 9, PINK)
    s.line(4, 10, 11, 10, PINK_MID)
    s.line(4, 11, 11, 11, VIOLET)
    # Rim & broth
    s.rect(3, 5, 12, 6, SAKURA, fill=True)
    s.line(4, 5, 11, 5, GOLD)
    s.px(5, 5, MINT)
    s.px(8, 5, GOLD_HI)
    imgs["item_midnight_ramen"] = save_icon(s, os.path.join(OUT_ITEMS, "item_midnight_ramen.png"))

    # 35mm Film Roll canister + film strip tail
    s = Sprite(16, 16)
    # Film tail sticking out right
    s.rect(9, 6, 13, 11, VIOLET_DARK, fill=True)
    for x in (10, 12):
        s.px(x, 6, CREAM)
        s.px(x, 11, CREAM)
    s.line(9, 8, 12, 8, CYAN)
    s.line(9, 9, 12, 9, PINK_MID)
    # Canister
    s.rect(3, 4, 8, 12, CYAN_DARK, fill=True)
    s.rect(4, 4, 6, 12, CYAN, fill=True)
    s.rect(4, 7, 7, 9, GOLD, fill=True)
    s.line(3, 4, 8, 4, GOLD_HI)
    s.line(3, 12, 8, 12, NAVY)
    s.rect(5, 2, 6, 3, LILAC, fill=True)
    s.px(4, 6, CYAN_HI)
    imgs["item_film_roll"] = save_icon(s, os.path.join(OUT_ITEMS, "item_film_roll.png"))

    # Mochi Cat Treat (cute pink fish biscuit!)
    s = Sprite(16, 16)
    # Tail fin
    s.polygon([(10, 7), (13, 4), (13, 11)], PINK_MID, fill=True)
    s.line(12, 5, 12, 10, SAKURA)
    # Fish body
    s.ellipse(2, 4, 11, 11, PINK, fill=True)
    s.ellipse(3, 4, 10, 9, SAKURA, fill=True, only="opaque")
    s.ellipse(3, 5, 7, 7, SAKURA_HI, fill=True, only="opaque")
    # Eye + sparkle
    s.px(4, 6, INK)
    s.px(5, 5, WHITE)
    # Little dorsal fin
    s.line(6, 3, 8, 3, PINK_MID)
    s.px(7, 8, PINK_DARK)
    s.px(8, 7, PINK_DARK)
    imgs["item_mochi_treat"] = save_icon(s, os.path.join(OUT_ITEMS, "item_mochi_treat.png"))

    # Code USB Flash Drive (violet & glowing cyan neon!)
    s = Sprite(16, 16)
    # Metal plug
    s.rect(9, 3, 12, 6, LILAC, fill=True)
    s.px(10, 4, NAVY_DEEP)
    s.px(11, 4, WHITE)
    # Diagonal body drawn cleanly
    s.rect(4, 6, 10, 12, VIOLET_DARK, fill=True)
    s.rect(4, 5, 9, 11, VIOLET, fill=True)
    s.rect(5, 6, 8, 10, VIOLET_LT, fill=True)
    # Neon cyan LED strip
    s.line(5, 8, 8, 8, CYAN)
    s.px(6, 8, CYAN_HI)
    s.px(4, 11, PINK_MID)
    s.px(5, 12, GOLD)
    imgs["item_usb_drive"] = save_icon(s, os.path.join(OUT_ITEMS, "item_usb_drive.png"))

    return imgs


# ---------------------------------------------------------------------------
# 2. HUB TAB, STAT & EQUIPMENT SILHOUETTE ICONS (12x12 -> 16x16 crisp!)
# ---------------------------------------------------------------------------
def build_icons() -> dict[str, Image.Image]:
    imgs = {}

    # Bag icon
    s = Sprite(16, 16)
    s.line(6, 3, 9, 3, GOLD_HI)
    s.px(5, 4, GOLD)
    s.px(10, 4, GOLD)
    s.rect(3, 5, 12, 12, BROWN, fill=True)
    s.rect(3, 5, 12, 8, BROWN_LT, fill=True)
    s.line(3, 8, 12, 8, BROWN_DK)
    s.rect(7, 7, 8, 10, GOLD_HI, fill=True)
    s.line(4, 12, 11, 12, BROWN_DK)
    imgs["tab_bag"] = save_icon(s, os.path.join(OUT_ICONS, "tab_bag.png"))

    # Wardrobe shirt icon
    s = Sprite(16, 16)
    s.polygon([(5, 3), (10, 3), (13, 6), (11, 8), (10, 7), (10, 12), (5, 12), (5, 7), (4, 8), (2, 6)], PINK_MID, fill=True)
    s.rect(6, 5, 9, 11, SAKURA, fill=True)
    s.rect(7, 3, 8, 4, NAVY_DEEP, fill=True)
    s.line(6, 11, 9, 11, PINK_DARK)
    imgs["tab_wardrobe"] = save_icon(s, os.path.join(OUT_ICONS, "tab_wardrobe.png"))

    # Skills sparkles icon
    s = Sprite(16, 16)
    # Main star
    for dy in range(-5, 6):
        s.px(7, 7 + dy, GOLD if abs(dy) > 2 else GOLD_HI)
    for dx in range(-5, 6):
        s.px(7 + dx, 7, GOLD if abs(dx) > 2 else GOLD_HI)
    s.rect(6, 6, 8, 8, WHITE, fill=True)
    # Small cyan star
    s.px(12, 3, CYAN_HI)
    s.px(11, 3, CYAN)
    s.px(13, 3, CYAN)
    s.px(12, 2, CYAN)
    s.px(12, 4, CYAN)
    # Mini pink star
    s.px(3, 12, SAKURA_HI)
    s.px(2, 12, PINK)
    s.px(4, 12, PINK)
    s.px(3, 11, PINK)
    s.px(3, 13, PINK)
    imgs["tab_skills"] = save_icon(s, os.path.join(OUT_ICONS, "tab_skills.png"))

    # NPCs heart icon
    heart_rows = [
        "....xxx..xxx....",
        "...xaaaxxaabx...",
        "..xawwaaabaabx..",
        "..xawaaaaaabbx..",
        "..xaaaaaaaabbx..",
        "...xaaaaaaabx...",
        "....xaaaaabx....",
        ".....xaaabx.....",
        "......xabx......",
        ".......xx.......",
    ]
    legend_h = {"x": INK, "a": PINK_MID, "b": PINK_DARK, "w": SAKURA_HI}
    s = Sprite(16, 16)
    for y, row in enumerate(heart_rows):
        for x, ch in enumerate(row):
            if ch in legend_h:
                s.px(x, y + 3, legend_h[ch])
    s.save_png(os.path.join(OUT_ICONS, "tab_heart.png"))
    imgs["tab_heart"] = Image.open(os.path.join(OUT_ICONS, "tab_heart.png")).convert("RGBA")
    imgs["tab_npcs"] = Image.open(os.path.join(OUT_ICONS, "tab_heart.png")).convert("RGBA")
    s.save_png(os.path.join(OUT_ICONS, "tab_npcs.png"))

    # Empty heart icon
    legend_he = {"x": VIOLET_LT, "a": NAVY, "b": NAVY_DEEP, "w": VIOLET_DARK}
    s = Sprite(16, 16)
    for y, row in enumerate(heart_rows):
        for x, ch in enumerate(row):
            if ch in legend_he:
                s.px(x, y + 3, legend_he[ch])
    s.save_png(os.path.join(OUT_ICONS, "tab_heart_empty.png"))
    imgs["tab_heart_empty"] = Image.open(os.path.join(OUT_ICONS, "tab_heart_empty.png")).convert("RGBA")

    # Map folded icon
    s = Sprite(16, 16)
    s.polygon([(2, 4), (6, 3), (10, 5), (13, 4), (13, 12), (10, 13), (6, 11), (2, 12)], CYAN, fill=True)
    s.polygon([(6, 3), (10, 5), (10, 13), (6, 11)], CYAN_DARK, fill=True)
    s.line(3, 6, 5, 6, MINT)
    s.line(7, 8, 9, 9, GOLD)
    s.px(11, 7, PINK)
    s.px(11, 6, PINK)
    s.px(11, 8, SAKURA_HI)
    imgs["tab_map"] = save_icon(s, os.path.join(OUT_ICONS, "tab_map.png"))

    # Phone icon
    s = Sprite(16, 16)
    s.rect(4, 2, 11, 13, VIOLET_LT, fill=True)
    s.rect(5, 3, 10, 11, NAVY_DEEP, fill=True)
    s.rect(6, 4, 9, 9, CYAN, fill=True)
    s.rect(6, 7, 9, 9, PINK_MID, fill=True)
    s.px(7, 12, GOLD_HI)
    s.px(6, 5, WHITE)
    imgs["tab_phone"] = save_icon(s, os.path.join(OUT_ICONS, "tab_phone.png"))

    # Coin icon
    s = Sprite(16, 16)
    s.circle(7, 7, 5, GOLD_DK, fill=True)
    s.circle(7, 7, 4, GOLD, fill=True)
    s.line(7, 4, 7, 10, GOLD_HI)
    s.px(5, 5, WHITE)
    s.px(6, 4, WHITE)
    imgs["tab_coin"] = save_icon(s, os.path.join(OUT_ICONS, "tab_coin.png"))

    # Padlock icon (for locked bag slots!)
    s = Sprite(16, 16)
    s.line(5, 4, 10, 4, VIOLET_LT)
    s.line(5, 4, 5, 7, VIOLET_LT)
    s.line(10, 4, 10, 7, VIOLET_LT)
    s.rect(4, 7, 11, 12, VIOLET_DARK, fill=True)
    s.line(4, 7, 11, 7, VIOLET_LT)
    s.px(7, 9, LILAC)
    s.px(8, 9, LILAC)
    s.line(7, 10, 8, 10, NAVY_DEEP)
    imgs["tab_lock"] = save_icon(s, os.path.join(OUT_ICONS, "tab_lock.png"))

    # Stat icons: Coding / Photo / Net / Energy / Food
    s = Sprite(16, 16)
    s.rect(2, 3, 13, 11, NAVY_DEEP, fill=True)
    s.line(2, 3, 13, 3, CYAN)
    s.px(4, 6, MINT); s.px(5, 7, MINT); s.px(4, 8, MINT)
    s.line(7, 9, 10, 9, CYAN_HI)
    s.line(5, 13, 10, 13, LILAC)
    imgs["stat_code"] = save_icon(s, os.path.join(OUT_ICONS, "stat_code.png"))

    s = Sprite(16, 16)
    s.rect(2, 5, 13, 12, PINK_MID, fill=True)
    s.rect(5, 3, 10, 5, SAKURA, fill=True)
    s.circle(7, 8, 2, NAVY_DEEP, fill=True)
    s.px(7, 8, CYAN)
    s.px(11, 6, GOLD_HI)
    imgs["stat_photo"] = save_icon(s, os.path.join(OUT_ICONS, "stat_photo.png"))

    s = Sprite(16, 16)
    s.circle(7, 7, 5, BLUE, fill=True)
    s.line(3, 7, 11, 7, CYAN_HI)
    s.line(7, 3, 7, 11, CYAN_HI)
    s.px(4, 4, CYAN); s.px(10, 10, GOLD)
    imgs["stat_net"] = save_icon(s, os.path.join(OUT_ICONS, "stat_net.png"))

    # Equipment silhouette icons (soft lilac-lavender monochrome for empty slots!)
    SIL = "#69568f"
    sil_defs = {
        "slot_hat": [
            "................",
            "......xxxx......",
            ".....xxxxxx.....",
            "....xxxxxxxx....",
            "...xxxxxxxxxx...",
            "..xxxxxxxxxxxx..",
            "..xxx......xxx..",
        ],
        "slot_hair": [
            ".....xxxxxx.....",
            "....xxxxxxxx....",
            "...xx..xx..xx...",
            "...x........x...",
            "..xx........xx..",
            "..xx........xx..",
            "..x..........x..",
            ".x............x.",
        ],
        "slot_top": [
            "....xxx..xxx....",
            "...xxxxxxxxxx...",
            "..xxxxxxxxxxxx..",
            "..xx.xxxxxx.xx..",
            ".....xxxxxx.....",
            ".....xxxxxx.....",
            ".....xxxxxx.....",
            ".....xx..xx.....",
        ],
        "slot_bottom": [
            "....xxxxxxxx....",
            "....xxxxxxxx....",
            "....xxx..xxx....",
            "....xxx..xxx....",
            "...xxx....xxx...",
            "...xxx....xxx...",
            "...xx......xx...",
        ],
        "slot_shoes": [
            "....xxx.........",
            "....xxx.........",
            "....xxx.........",
            "....xxxxx.......",
            "....xxxxxxx.....",
            "...xxxxxxxxx....",
            "...xxxxxxxxx....",
        ],
        "slot_acc": [
            "......xxxx......",
            ".....x....x.....",
            "..xxxxxxxxxxxx..",
            "..xxxx.xx.xxxx..",
            "..xxx..xx..xxx..",
            "..xxxx.xx.xxxx..",
            "..xxxxxxxxxxxx..",
        ],
    }
    for name, rows in sil_defs.items():
        s = Sprite(16, 16)
        y_off = (16 - len(rows)) // 2
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch == "x":
                    s.px(x, y + y_off, SIL)
        s.save_png(os.path.join(OUT_ICONS, f"{name}.png"))
        imgs[name] = Image.open(os.path.join(OUT_ICONS, f"{name}.png")).convert("RGBA")

    # Pixel Mochi portrait (32x32 cozy black cat with cyan eyes & pink collar bell!)
    s = Sprite(32, 32)
    s.rect(0, 0, 31, 31, NAVY, fill=True)
    s.dither(0, 0, 31, 31, NAVY, PLUM, mix=0.35, pattern="bayer4")
    # Ears
    s.polygon([(6, 14), (7, 5), (13, 10)], "#2b2d42", fill=True)
    s.polygon([(8, 12), (8, 7), (12, 10)], PINK_MID, fill=True)
    s.polygon([(25, 14), (24, 5), (18, 10)], "#2b2d42", fill=True)
    s.polygon([(23, 12), (23, 7), (19, 10)], PINK_MID, fill=True)
    # Head & shoulders
    s.ellipse(6, 9, 25, 24, "#2b2d42", fill=True)
    s.ellipse(7, 10, 24, 21, "#3c3f5e", fill=True, only="opaque")
    s.ellipse(8, 22, 23, 31, "#2b2d42", fill=True)
    # Highlight forehead tuft
    s.line(12, 11, 18, 11, "#575b82")
    # Glowing cyan cat eyes
    s.rect(10, 15, 13, 17, CYAN, fill=True)
    s.rect(18, 15, 21, 17, CYAN, fill=True)
    s.line(11, 15, 11, 17, NAVY_DEEP)
    s.line(19, 15, 19, 17, NAVY_DEEP)
    s.px(12, 15, WHITE)
    s.px(20, 15, WHITE)
    # Nose & blush
    s.px(15, 19, SAKURA); s.px(16, 19, SAKURA)
    s.px(14, 20, LILAC); s.px(17, 20, LILAC)
    s.line(9, 18, 10, 18, PINK_MID)
    s.line(21, 18, 22, 18, PINK_MID)
    # Pink collar + gold bell
    s.line(10, 24, 21, 24, PINK)
    s.line(11, 25, 20, 25, PINK_DARK)
    s.circle(15, 26, 2, GOLD, fill=True)
    s.px(14, 25, GOLD_HI)
    s.px(15, 27, GOLD_DK)
    s.save_png(os.path.join(OUT_ICONS, "portrait_mochi.png"))
    imgs["portrait_mochi"] = Image.open(os.path.join(OUT_ICONS, "portrait_mochi.png")).convert("RGBA")

    return imgs


# ---------------------------------------------------------------------------
# 3. 32x32 SHADED Y2K DESKTOP ICONS (Directly styled after image_3.png!)
# ---------------------------------------------------------------------------
def build_desktop_icons() -> dict[str, Image.Image]:
    imgs = {}

    # TERMINAL (lavender/violet CRT monitor with cyan >_ prompt)
    s = Sprite(32, 32)
    s.rect(3, 4, 28, 23, VIOLET_LT, fill=True)
    s.rect(4, 5, 27, 22, LILAC, fill=True)
    s.rect(5, 6, 26, 20, NAVY_DEEP, fill=True)
    s.line(5, 6, 26, 6, PINK)
    s.line(5, 7, 26, 7, PINK_DARK)
    # Prompt >_
    s.line(8, 11, 11, 14, CYAN); s.line(11, 14, 8, 17, CYAN)
    s.line(9, 11, 12, 14, CYAN_HI); s.line(12, 14, 9, 17, CYAN_HI)
    s.rect(14, 16, 20, 17, MINT, fill=True)
    # Code lines faintly glowing
    s.line(8, 10, 18, 10, VIOLET)
    s.line(16, 13, 23, 13, PINK_MID)
    # Stand
    s.rect(12, 24, 19, 26, VIOLET, fill=True)
    s.rect(8, 27, 23, 29, BLUE, fill=True)
    s.line(8, 27, 23, 27, CYAN_HI)
    imgs["desk_terminal"] = save_icon(s, os.path.join(OUT_DESK, "desk_terminal.png"))

    # NEONLAB (camera + sakura/cyan glossy lens inspired by image_3.png camera.png!)
    s = Sprite(32, 32)
    # Camera top bump & flash
    s.rect(9, 5, 19, 9, LILAC, fill=True)
    s.rect(10, 6, 18, 8, SAKURA, fill=True)
    s.rect(22, 6, 26, 9, GOLD, fill=True)
    # Body
    s.rect(3, 9, 28, 25, BLUE_DK, fill=True)
    s.rect(4, 10, 27, 24, BLUE, fill=True)
    s.rect(4, 10, 27, 15, LILAC, fill=True)
    s.line(4, 15, 27, 15, PINK)
    s.line(4, 16, 27, 16, PINK_DARK)
    # Lens
    s.circle(16, 18, 6, INK, fill=True)
    s.circle(16, 18, 5, VIOLET_LT, fill=True)
    s.circle(16, 18, 4, NAVY_DEEP, fill=True)
    s.circle(16, 18, 3, CYAN_DARK, fill=True)
    s.circle(16, 18, 2, CYAN, fill=True)
    s.px(14, 16, WHITE); s.px(15, 16, WHITE); s.px(14, 17, CYAN_HI)
    # Sparkle
    s.px(25, 12, WHITE); s.px(24, 12, PINK_MID); s.px(26, 12, PINK_MID)
    s.px(25, 11, PINK_MID); s.px(25, 13, PINK_MID)
    s.rect(6, 12, 9, 13, GOLD_HI, fill=True)
    imgs["desk_neonlab"] = save_icon(s, os.path.join(OUT_DESK, "desk_neonlab.png"))

    # GALLERY (framed pink/lavender landscape image_editor.png vibe!)
    s = Sprite(32, 32)
    s.rect(3, 4, 28, 27, LILAC, fill=True)
    s.rect(4, 5, 27, 26, SAKURA, fill=True)
    s.rect(6, 7, 25, 24, BLUE, fill=True)
    # Sunset/neon sky inside frame
    s.rect(6, 7, 25, 15, VIOLET, fill=True)
    s.rect(6, 12, 25, 17, PINK_MID, fill=True)
    s.circle(19, 11, 2, GOLD_HI, fill=True)
    # Galata silhouette + mountains + water
    s.polygon([(6, 20), (12, 13), (18, 20)], NAVY, fill=True)
    s.rect(20, 14, 23, 21, NAVY_DEEP, fill=True)
    s.polygon([(19, 14), (21, 10), (24, 14)], NAVY_DEEP, fill=True)
    s.rect(6, 20, 25, 24, BLUE_DK, fill=True)
    s.line(8, 22, 17, 22, CYAN)
    s.line(18, 23, 24, 23, SAKURA)
    imgs["desk_gallery"] = save_icon(s, os.path.join(OUT_DESK, "desk_gallery.png"))

    # BROWSER (globe inside lavender/pink browser window)
    s = Sprite(32, 32)
    s.rect(2, 5, 29, 27, LILAC, fill=True)
    s.rect(3, 6, 28, 10, PINK, fill=True)
    s.px(5, 8, GOLD_HI); s.px(8, 8, MINT); s.px(11, 8, CYAN_HI)
    s.rect(3, 11, 28, 26, NAVY, fill=True)
    # Globe
    s.circle(15, 18, 6, BLUE, fill=True)
    s.ellipse(11, 12, 19, 24, CYAN_DARK, fill=True, only="opaque")
    s.circle(13, 16, 2, MINT, fill=True, only="opaque")
    s.circle(18, 20, 2, MINT, fill=True, only="opaque")
    s.line(9, 18, 21, 18, CYAN_HI)
    s.line(15, 12, 15, 24, CYAN_HI)
    # Spark cursor arrow
    s.polygon([(20, 18), (27, 22), (24, 23), (23, 26)], GOLD_HI, fill=True)
    imgs["desk_browser"] = save_icon(s, os.path.join(OUT_DESK, "desk_browser.png"))

    # NOTES (curled yellow/lilac sticky note + cyan thumbtack from image_3.png!)
    s = Sprite(32, 32)
    s.polygon([(5, 6), (26, 6), (26, 22), (20, 27), (5, 27)], GOLD, fill=True)
    s.rect(6, 7, 25, 13, GOLD_HI, fill=True)
    s.polygon([(20, 22), (26, 22), (20, 27)], GOLD_DK, fill=True)
    s.line(9, 14, 22, 14, PINK_DARK)
    s.line(9, 17, 20, 17, VIOLET)
    s.line(9, 20, 17, 20, VIOLET)
    # Thumbtack cyan
    s.circle(15, 6, 3, CYAN_DARK, fill=True)
    s.circle(15, 5, 2, CYAN, fill=True)
    s.px(14, 4, WHITE)
    imgs["desk_notes"] = save_icon(s, os.path.join(OUT_DESK, "desk_notes.png"))

    # CONTACTS (spiral purple notebook with rainbow tabs from image_3.png contact_book.png!)
    s = Sprite(32, 32)
    s.rect(6, 4, 24, 27, VIOLET_LT, fill=True)
    s.rect(7, 5, 23, 26, SAKURA_HI, fill=True)
    s.rect(5, 4, 9, 27, VIOLET, fill=True)
    for y in (7, 11, 15, 19, 23):
        s.line(3, y, 7, y, LILAC_HI)
    # Right colorful index tabs
    for y, col in [(6, PINK), (11, GOLD), (16, MINT), (21, CYAN)]:
        s.rect(25, y, 28, y + 3, col, fill=True)
    # Little heart & lines on cover
    s.rect(12, 10, 20, 11, VIOLET, fill=True)
    s.rect(12, 14, 18, 15, PINK_MID, fill=True)
    s.rect(12, 18, 21, 19, BLUE, fill=True)
    s.rect(12, 22, 17, 23, VIOLET_LT, fill=True)
    imgs["desk_contacts"] = save_icon(s, os.path.join(OUT_DESK, "desk_contacts.png"))

    # LO-FI MUSIC (mini synth keyboard + floating magenta notes from image_3.png!)
    s = Sprite(32, 32)
    # Keyboard base
    s.rect(3, 16, 28, 26, VIOLET, fill=True)
    s.rect(4, 17, 27, 25, CREAM, fill=True)
    for x in (8, 13, 18, 23):
        s.line(x, 17, x, 25, LILAC)
    for x in (6, 11, 19, 24):
        s.rect(x, 17, x + 2, 21, NAVY_DEEP, fill=True)
    s.line(3, 15, 28, 15, PINK)
    # Floating music notes
    s.line(11, 5, 11, 12, CYAN)
    s.line(19, 4, 19, 11, PINK)
    s.line(11, 5, 19, 4, LILAC)
    s.line(11, 6, 19, 5, PINK_MID)
    s.circle(9, 12, 2, CYAN, fill=True)
    s.circle(17, 11, 2, PINK, fill=True)
    imgs["desk_music"] = save_icon(s, os.path.join(OUT_DESK, "desk_music.png"))

    # RECYCLE BIN (cute Y2K lavender cyber trash can)
    s = Sprite(32, 32)
    s.rect(8, 8, 23, 27, VIOLET_LT, fill=True)
    s.rect(9, 9, 22, 26, LILAC, fill=True)
    for x in (11, 15, 19):
        s.line(x, 12, x + 1, 24, BLUE_DK)
    s.rect(6, 5, 25, 8, BLUE, fill=True)
    s.line(12, 3, 19, 3, CYAN_HI)
    s.px(12, 4, CYAN); s.px(19, 4, CYAN)
    s.line(6, 5, 25, 5, CYAN_HI)
    imgs["desk_trash"] = save_icon(s, os.path.join(OUT_DESK, "desk_trash.png"))

    return imgs


# ---------------------------------------------------------------------------
# 4. ATMOSPHERIC BACKGROUNDS (640x360 Sakura Moon Hub & 600x300 PC Wallpaper)
# ---------------------------------------------------------------------------
def build_hub_bg() -> Image.Image:
    W, H = 640, 360
    img = Image.new("RGBA", (W, H), (14, 11, 32, 255))
    dr = ImageDraw.Draw(img, "RGBA")

    # Subtle radial halftone dot sky (composited onto opaque base so alpha stays 255!)
    ht = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(ht, "RGBA")
    for y in range(6, H, 12):
        for x in range(6, W, 12):
            dist = math.hypot((x - W / 2) / 1.45, y - H / 2)
            if dist < 185:
                hd.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(72, 46, 122, 100))
            elif dist < 275:
                hd.rectangle((x - 1, y - 1, x, y), fill=(54, 36, 98, 85))
            else:
                hd.point((x, y), fill=(46, 32, 86, 70))
    img.alpha_composite(ht)
    dr = ImageDraw.Draw(img)

    # Giant soft sakura-pink crescent moon (image_2.png inspired!)
    moon_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(moon_layer, "RGBA")
    cx, cy = 320, 180
    md.ellipse((cx - 158, cy - 158, cx + 158, cy + 158), fill=(255, 110, 178, 36))
    md.ellipse((cx - 144, cy - 144, cx + 144, cy + 144), fill=(224, 130, 190, 215))
    md.ellipse((cx - 134, cy - 134, cx + 134, cy + 134), fill=(255, 192, 224, 175))
    # Punch out crescent interior cleanly with transparency!
    md.ellipse((cx - 106, cy - 152, cx + 154, cy + 114), fill=(0, 0, 0, 0))
    img.alpha_composite(moon_layer)

    # Lush pixel cherry blossom canopy clusters + violet branches (image_2.png!)
    def draw_blossom_puff(bx: int, by: int, rad: int, seed: int):
        rr = random.Random(seed)
        # Dark plum base mass
        for _ in range(9):
            ox = rr.randint(-rad, rad)
            oy = rr.randint(-rad // 2, rad // 2)
            r2 = rr.randint(rad // 2, rad)
            dr.ellipse((bx + ox - r2, by + oy - r2 // 2, bx + ox + r2, by + oy + r2 // 2), fill=(62, 26, 58, 255))
        # Mid magenta-pink puffs
        for _ in range(11):
            ox = rr.randint(-rad, rad)
            oy = rr.randint(-rad // 2 - 4, rad // 3)
            r2 = rr.randint(rad // 3, int(rad * 0.7))
            dr.ellipse((bx + ox - r2, by + oy - r2 // 2, bx + ox + r2, by + oy + r2 // 2), fill=(224, 84, 146, 255))
        # Bright sakura highlights along top-left edge
        for _ in range(9):
            ox = rr.randint(-rad + 2, rad - 2)
            oy = rr.randint(-rad // 2 - 6, 2)
            r2 = rr.randint(4, max(6, rad // 3))
            dr.ellipse((bx + ox - r2, by + oy - r2 // 2, bx + ox + r2, by + oy + r2 // 2), fill=(255, 166, 207, 255))
        # Crisp bright pixel specks
        for _ in range(12):
            ox = rr.randint(-rad, rad)
            oy = rr.randint(-rad // 2 - 6, rad // 4)
            dr.rectangle((bx + ox, by + oy, bx + ox + 1, by + oy + 1), fill=(255, 224, 239, 255))

    dr.line((640, 12, 516, 48), fill=(42, 22, 52, 255), width=8)
    dr.line((560, 34, 594, 86), fill=(42, 22, 52, 255), width=5)
    dr.line((0, 326, 118, 286), fill=(42, 22, 52, 255), width=8)
    dr.line((0, 22, 82, 42), fill=(42, 22, 52, 255), width=6)
    draw_blossom_puff(578, 34, 34, 1)
    draw_blossom_puff(618, 72, 26, 2)
    draw_blossom_puff(44, 304, 34, 3)
    draw_blossom_puff(32, 28, 26, 4)

    # Hanging golden star charms (image_2.png!)
    for sx, sy0, sy1 in [(532, 46, 108), (594, 62, 134), (72, 30, 92), (18, 42, 98)]:
        dr.line((sx, sy0, sx, sy1), fill=(196, 168, 255, 180), width=1)
        dr.rectangle((sx - 3, sy1, sx + 3, sy1), fill=(255, 209, 102, 255))
        dr.rectangle((sx, sy1 - 3, sx, sy1 + 3), fill=(255, 209, 102, 255))
        dr.rectangle((sx - 1, sy1 - 1, sx + 1, sy1 + 1), fill=(255, 248, 200, 255))

    # Drifting sakura petals
    rng = random.Random(42)
    for _ in range(30):
        px = rng.randint(8, W - 8)
        py = rng.randint(8, H - 8)
        col = rng.choice([(255, 166, 207, 155), (255, 104, 173, 135), (255, 240, 176, 120)])
        dr.rectangle((px, py, px + 2, py + 1), fill=col)

    path = os.path.join(OUT_BG, "hub_bg_sakura_moon.png")
    img = img.convert("RGB").convert("RGBA")
    img.save(path)
    return img


def build_pc_wallpaper() -> Image.Image:
    W, H = 600, 300
    img = Image.new("RGBA", (W, H), (16, 11, 36, 255))
    dr = ImageDraw.Draw(img, "RGBA")

    # Sky gradient with clean Bayer dithering
    bands = [
        (0, 44, (14, 10, 34)),
        (44, 86, (26, 17, 56)),
        (86, 126, (44, 22, 78)),
        (126, 164, (74, 30, 98)),
        (164, 198, (112, 38, 112)),
        (198, 218, (148, 52, 122)),
    ]
    bayer2 = ((0, 2), (3, 1))
    for i, (y0, y1, col) in enumerate(bands):
        dr.rectangle((0, y0, W, y1), fill=col + (255,))
        if i + 1 < len(bands):
            nxt = bands[i + 1][2] + (255,)
            for y in range(y1 - 8, y1, 2):
                for x in range(0, W, 2):
                    if bayer2[(y // 2) % 2][(x // 2) % 2] < ((y - (y1 - 8)) // 2):
                        dr.rectangle((x, y, x + 1, y + 1), fill=nxt)

    # Subtle stars
    rng = random.Random(2077)
    for _ in range(95):
        sx = rng.randint(6, W - 6)
        sy = rng.randint(4, 152)
        sc = rng.choice([(255, 255, 255, 190), (196, 168, 255, 165), (69, 240, 255, 160), (255, 166, 207, 170)])
        dr.rectangle((sx, sy, sx + (0 if rng.random() > 0.25 else 1), sy + (0 if rng.random() > 0.2 else 1)), fill=sc)

    # Moon BEHIND the skyline — cleanly punched crescent with soft pink glow!
    moon_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(moon_layer, "RGBA")
    md.ellipse((340, 14, 484, 158), fill=(255, 110, 178, 38))
    md.ellipse((356, 30, 468, 142), fill=(255, 154, 204, 235))
    md.ellipse((386, 20, 496, 130), fill=(0, 0, 0, 0))
    img.alpha_composite(moon_layer)

    # Soft horizon clouds behind towers (composited properly!)
    cl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cl, "RGBA")
    for cx, cy, cw in [(90, 140, 120), (310, 128, 140), (490, 148, 110)]:
        cd.ellipse((cx - cw // 2, cy - 12, cx + cw // 2, cy + 12), fill=(190, 74, 146, 52))
    img.alpha_composite(cl)
    dr = ImageDraw.Draw(img)

    # Distant background towers (layered depth!)
    skyline_x = 0
    while skyline_x < W:
        bw = rng.randint(18, 38)
        bh = rng.randint(28, 88)
        top_y = 216 - bh
        dr.rectangle((skyline_x, top_y, skyline_x + bw, 216), fill=(26, 16, 52, 255))
        for wy in range(top_y + 8, 208, 9):
            for wx in range(skyline_x + 4, skyline_x + bw - 5, 7):
                if rng.random() < 0.28:
                    wc = rng.choice([(69, 240, 255, 135), (255, 95, 162, 145), (255, 209, 102, 135)])
                    dr.rectangle((wx, wy, wx + 2, wy + 2), fill=wc)
        skyline_x += bw + rng.randint(2, 8)

    # Bosphorus Suspension Bridge on the left-center (clean catenary + deck + alpha vertical cables!)
    bx0, bx1, by_top, by_deck = 62, 216, 112, 186
    dr.line((0, by_deck, 290, by_deck), fill=(69, 240, 255, 175), width=2)
    for tx in (bx0, bx1):
        dr.rectangle((tx, by_top, tx + 6, 216), fill=(24, 16, 48, 255))
        dr.rectangle((tx + 2, by_top + 2, tx + 4, 216), fill=(255, 118, 178, 200))
        dr.line((tx, by_top + 26, tx + 6, by_top + 26), fill=(255, 209, 102, 190), width=2)
    for x in range(bx0 + 3, bx1 + 3, 2):
        t = (x - (bx0 + 3)) / (bx1 - bx0)
        cy = int(by_top + 66 * (1.0 - (2 * t - 1) ** 2))
        dr.rectangle((x, cy, x + 1, cy + 1), fill=(255, 166, 207, 225))
        if (x - bx0) % 10 == 0 and cy < by_deck - 2:
            dr.line((x, cy + 2, x, by_deck - 1), fill=(196, 168, 255, 70), width=1)
    # Approach cables
    dr.line((0, by_deck - 8, bx0 + 2, by_top), fill=(255, 166, 207, 150), width=1)
    dr.line((bx1 + 4, by_top, 274, by_deck - 6), fill=(255, 166, 207, 150), width=1)

    # Iconic Galata Tower silhouette in foreground!
    gx = 278
    dr.rectangle((gx, 104, gx + 34, 216), fill=(14, 9, 28, 255))
    dr.rectangle((gx - 4, 98, gx + 38, 106), fill=(22, 14, 44, 255))
    dr.polygon([(gx - 2, 98), (gx + 17, 52), (gx + 36, 98)], fill=(14, 9, 28, 255))
    dr.line((gx + 17, 36, gx + 17, 52), fill=(255, 209, 102, 255), width=2)
    for wy in (116, 134, 154, 174):
        dr.rectangle((gx + 8, wy, gx + 12, wy + 7), fill=(255, 209, 102, 215))
        dr.rectangle((gx + 22, wy, gx + 26, wy + 7), fill=(255, 209, 102, 215))

    # Foreground dark harbor skyline rim
    for rx, rw, rh in [(342, 42, 72), (398, 28, 46), (434, 52, 92), (506, 36, 56), (552, 48, 76)]:
        dr.rectangle((rx, 216 - rh, rx + rw, 216), fill=(15, 10, 32, 255))
        dr.rectangle((rx + 4, 216 - rh - 3, rx + rw - 6, 216 - rh - 1), fill=(255, 60, 140, 200) if rx % 2 == 0 else (69, 240, 255, 200))
        for wy in range(216 - rh + 10, 206, 10):
            for wx in range(rx + 6, rx + rw - 6, 9):
                if rng.random() < 0.4:
                    dr.rectangle((wx, wy, wx + 3, wy + 3), fill=(255, 209, 102, 165) if rng.random() < 0.5 else (69, 240, 255, 165))

    # Dark Bosphorus water + gently shimmering reflections!
    dr.rectangle((0, 216, W, H), fill=(12, 9, 28, 255))
    dr.line((0, 216, W, 216), fill=(255, 95, 162, 150), width=1)
    for ry in range(221, H, 4):
        fade = max(0.2, 1.0 - (ry - 221) / (H - 221))
        for _ in range(12):
            rx = rng.randint(0, W - 24)
            rw = rng.randint(8, 28)
            base_c = rng.choice([(69, 240, 255), (255, 95, 162), (196, 168, 255), (255, 209, 102)])
            dr.rectangle((rx, ry, rx + rw, ry), fill=base_c + (int(85 * fade),))
        # Soft pink moon reflection shimmer beneath crescent!
        mw = int(28 + 18 * fade)
        mx = 402 + rng.randint(-12, 12)
        dr.rectangle((mx - mw // 2, ry, mx + mw // 2, ry), fill=(255, 154, 204, int(110 * fade)))

    path = os.path.join(OUT_BG, "pc_wallpaper_istanbul.png")
    img = img.convert("RGB").convert("RGBA")
    img.save(path)
    return img


# ---------------------------------------------------------------------------
# QA Contact Sheet Preview
# ---------------------------------------------------------------------------
def make_sheet(groups: list[tuple[str, dict[str, Image.Image]]], scale: int = 3):
    cols = 8
    cell = 36 * scale
    pad = 12
    total_rows = sum(math.ceil(len(g[1]) / cols) for g in groups) + len(groups)
    W = cols * cell + pad * 2
    H = total_rows * (cell // 1) + pad * 2
    sheet = Image.new("RGBA", (W, max(H, 200)), (20, 16, 40, 255))
    dr = ImageDraw.Draw(sheet)
    y = pad
    for title, imgs in groups:
        dr.text((pad, y + 6), title, fill=(255, 209, 102, 255))
        y += 28
        for idx, (name, im) in enumerate(imgs.items()):
            cx = pad + (idx % cols) * cell
            cy = y + (idx // cols) * cell
            dr.rectangle((cx + 4, cy + 4, cx + cell - 4, cy + cell - 4), fill=(36, 26, 66, 255), outline=(105, 82, 160, 255))
            up = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
            ox = cx + (cell - up.width) // 2
            oy = cy + (cell - up.height) // 2 - 6
            sheet.alpha_composite(up, (ox, oy))
            dr.text((cx + 6, cy + cell - 18), name.replace("item_", "").replace("desk_", "")[:12], fill=(235, 224, 255, 255))
        y += math.ceil(len(imgs) / cols) * cell + 16
    out = os.path.join(QA_DIR, "ui_icons_contact_sheet.png")
    sheet.crop((0, 0, W, min(H, y + 12))).save(out)
    print(f"Saved contact sheet: {out}")


def main():
    items = build_items()
    icons = build_icons()
    desk = build_desktop_icons()
    build_hub_bg()
    build_pc_wallpaper()
    make_sheet([
        ("INVENTORY ITEMS (16x16)", items),
        ("HUB ICONS & SILHOUETTES (16x16 / 32x32)", icons),
        ("Y2K DESKTOP ICONS (32x32)", desk),
    ], scale=3)
    print(f"Done! Generated {len(items)} items, {len(icons)} icons, {len(desk)} desktop icons, 2 backgrounds.")


if __name__ == "__main__":
    main()
