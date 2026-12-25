#!/usr/bin/env python3
"""Deterministic 16x16 Neo-Istanbul x Tokyo Neon starter pixel-art generator.

Produces crisp nearest-neighbor pixel assets with a cohesive twilight/neon palette:
- Deep Bosphorus indigo & wet stone cobblestones
- Warm Turkish amber streetlamps & tea-house interiors
- Tokyo-inspired cyan & magenta neon signage accents
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parents[2] / "game" / "assets" / "textures"

# Locked Neo-Istanbul x Tokyo Cyberpunk Cozy palette
P = {
    "transparent": (0, 0, 0, 0),
    "night_ink": (14, 16, 30, 255),
    "stone_dark": (30, 34, 54, 255),
    "stone_mid": (46, 51, 76, 255),
    "stone_light": (66, 73, 102, 255),
    "wet_cyan": (38, 128, 162, 255),
    "wet_magenta": (148, 48, 118, 255),
    "water_deep": (13, 24, 48, 255),
    "water_mid": (20, 42, 78, 255),
    "water_cyan": (54, 214, 232, 255),
    "water_pink": (244, 78, 164, 255),
    "wood_dark": (58, 36, 28, 255),
    "wood_mid": (92, 58, 42, 255),
    "wood_light": (128, 84, 58, 255),
    "wall_brick": (72, 46, 58, 255),
    "wall_trim": (106, 70, 82, 255),
    "amber_glow": (255, 196, 92, 255),
    "amber_warm": (235, 136, 54, 255),
    "neon_cyan": (72, 245, 255, 255),
    "neon_pink": (255, 76, 178, 255),
    "neon_mint": (94, 242, 178, 255),
    "skin": (242, 198, 162, 255),
    "skin_shadow": (204, 152, 118, 255),
    "hair_dark": (28, 22, 34, 255),
    "jacket": (26, 32, 52, 255),
    "apron": (168, 56, 78, 255),
    "cat_orange": (236, 146, 62, 255),
    "cat_stripe": (184, 92, 38, 255),
    "cat_cream": (252, 224, 182, 255),
    "white": (246, 248, 255, 255),
}


def px(img: Image.Image, x: int, y: int, color_key: str) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), P[color_key])


def fill_rect(img: Image.Image, x: int, y: int, w: int, h: int, color_key: str) -> None:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(img, xx, yy, color_key)


def make_tileset() -> None:
    """Create a 6x2 (96x32) 16x16 tile atlas for Karaköy Pier."""
    img = Image.new("RGBA", (96, 32), P["transparent"])

    # Tile (0,0): Wet cobblestone
    fill_rect(img, 0, 0, 16, 16, "stone_dark")
    for row in range(4):
        y = row * 4
        offset = (row % 2) * 4
        for col in range(4):
            x = (col * 4 + offset) % 16
            fill_rect(img, x, y, 3, 3, "stone_mid")
            px(img, x, y, "stone_light")
    px(img, 5, 6, "wet_cyan")
    px(img, 6, 6, "wet_cyan")
    px(img, 11, 13, "wet_magenta")

    # Tile (1,0): Bosphorus twilight water with neon shimmer
    fill_rect(img, 16, 0, 16, 16, "water_deep")
    for y in (2, 6, 10, 14):
        fill_rect(img, 18 + (y % 3), y, 6, 1, "water_mid")
    fill_rect(img, 20, 4, 4, 1, "water_cyan")
    fill_rect(img, 25, 11, 3, 1, "water_pink")

    # Tile (2,0): Wooden ferry pier planks
    fill_rect(img, 32, 0, 16, 16, "wood_dark")
    for row in range(4):
        y = row * 4
        fill_rect(img, 32, y, 16, 3, "wood_mid")
        fill_rect(img, 32, y, 16, 1, "wood_light")
        px(img, 34 + (row * 3) % 10, y + 1, "night_ink")

    # Tile (3,0): Stone waterfront quay edge
    fill_rect(img, 48, 0, 16, 16, "stone_light")
    fill_rect(img, 48, 12, 16, 4, "stone_dark")
    for x in range(48, 64, 4):
        fill_rect(img, x, 2, 3, 9, "stone_mid")
        px(img, x, 13, "wet_cyan")

    # Tile (4,0): Café historic brick wall
    fill_rect(img, 64, 0, 16, 16, "night_ink")
    for row in range(4):
        y = row * 4
        off = (row % 2) * 4
        for col in range(2):
            x = 64 + ((col * 8 + off) % 16)
            fill_rect(img, x, y, 7, 3, "wall_brick")
            px(img, x, y, "wall_trim")

    # Tile (5,0): Warm glowing café window
    fill_rect(img, 80, 0, 16, 16, "wall_brick")
    fill_rect(img, 82, 2, 12, 11, "night_ink")
    fill_rect(img, 83, 3, 10, 9, "amber_warm")
    fill_rect(img, 84, 4, 8, 6, "amber_glow")
    fill_rect(img, 87, 3, 2, 9, "wood_dark")
    fill_rect(img, 83, 7, 10, 1, "wood_dark")
    fill_rect(img, 81, 13, 14, 2, "wood_mid")

    # Tile (0,1): Cozy café wood floor
    fill_rect(img, 0, 16, 16, 16, "wood_mid")
    for x in range(0, 16, 4):
        fill_rect(img, x, 16, 1, 16, "wood_dark")
        px(img, x + 2, 20, "wood_light")

    # Tile (1,1): Neon cyberpunk sign panel (cyan/pink)
    fill_rect(img, 16, 16, 16, 16, "night_ink")
    fill_rect(img, 17, 18, 14, 12, "stone_dark")
    fill_rect(img, 18, 19, 12, 1, "neon_cyan")
    fill_rect(img, 18, 28, 12, 1, "neon_pink")
    fill_rect(img, 20, 22, 3, 4, "neon_cyan")
    fill_rect(img, 25, 22, 3, 4, "neon_pink")

    # Tile (2,1): Laptop / Coding Desk prop
    fill_rect(img, 32, 16, 16, 16, "transparent")
    fill_rect(img, 33, 22, 14, 8, "wood_dark")
    fill_rect(img, 34, 21, 12, 6, "wood_light")
    fill_rect(img, 36, 18, 8, 5, "night_ink")
    fill_rect(img, 37, 19, 6, 3, "neon_mint")
    fill_rect(img, 44, 23, 2, 2, "amber_glow")  # tea cup

    # Tile (3,1): Turkish streetlamp post
    fill_rect(img, 48, 16, 16, 16, "transparent")
    fill_rect(img, 55, 22, 2, 10, "night_ink")
    fill_rect(img, 53, 17, 6, 5, "amber_warm")
    fill_rect(img, 54, 18, 4, 3, "amber_glow")
    fill_rect(img, 54, 16, 4, 1, "stone_light")

    img.save(OUT_DIR / "neo_istanbul_tiles.png")


def make_character(filename: str, jacket_color: str, accent_color: str, has_camera: bool) -> None:
    """Create a 16x24 pixel character sprite."""
    img = Image.new("RGBA", (16, 24), P["transparent"])
    # Soft drop shadow
    fill_rect(img, 4, 22, 8, 2, "night_ink")
    # Boots
    fill_rect(img, 5, 19, 2, 3, "night_ink")
    fill_rect(img, 9, 19, 2, 3, "night_ink")
    # Trousers
    fill_rect(img, 5, 16, 6, 3, "stone_dark")
    # Jacket / torso
    fill_rect(img, 4, 10, 8, 7, jacket_color)
    fill_rect(img, 4, 10, 1, 7, accent_color)
    fill_rect(img, 11, 10, 1, 7, accent_color)
    # Hands
    fill_rect(img, 3, 13, 1, 3, "skin")
    fill_rect(img, 12, 13, 1, 3, "skin")
    # Retro camera across chest
    if has_camera:
        fill_rect(img, 6, 12, 4, 3, "night_ink")
        fill_rect(img, 7, 13, 2, 1, "neon_cyan")
    # Head
    fill_rect(img, 5, 4, 6, 6, "skin")
    fill_rect(img, 5, 9, 6, 1, "skin_shadow")
    # Hair
    fill_rect(img, 4, 2, 8, 3, "hair_dark")
    fill_rect(img, 4, 4, 1, 4, "hair_dark")
    fill_rect(img, 11, 4, 1, 4, "hair_dark")
    # Eyes
    px(img, 6, 7, "night_ink")
    px(img, 9, 7, "night_ink")
    img.save(OUT_DIR / filename)


def make_cat() -> None:
    """Create a 16x16 iconic Istanbul orange tabby street cat."""
    img = Image.new("RGBA", (16, 16), P["transparent"])
    # Shadow
    fill_rect(img, 3, 14, 10, 1, "night_ink")
    # Body
    fill_rect(img, 4, 8, 7, 6, "cat_orange")
    fill_rect(img, 5, 10, 5, 4, "cat_cream")
    px(img, 6, 9, "cat_stripe")
    px(img, 9, 9, "cat_stripe")
    # Tail curled up
    fill_rect(img, 11, 7, 2, 5, "cat_orange")
    px(img, 12, 6, "cat_stripe")
    # Head + ears
    fill_rect(img, 4, 4, 6, 4, "cat_orange")
    px(img, 4, 3, "cat_stripe")
    px(img, 9, 3, "cat_stripe")
    # Bright eyes
    px(img, 5, 6, "neon_mint")
    px(img, 8, 6, "neon_mint")
    img.save(OUT_DIR / "istanbul_cat.png")


def make_portrait(filename: str, bg_accent: str, outfit: str) -> None:
    """Create a 64x64 crisp Stardew-scale dialogue portrait (drawn at 32x32 then 2x nearest)."""
    small = Image.new("RGBA", (32, 32), P["night_ink"])
    fill_rect(small, 1, 1, 30, 30, "stone_dark")
    # Neon horizon stripes in background
    fill_rect(small, 2, 22, 28, 2, bg_accent)
    fill_rect(small, 2, 25, 28, 1, "amber_warm")
    # Shoulders
    fill_rect(small, 7, 22, 18, 9, outfit)
    fill_rect(small, 9, 22, 14, 2, "neon_cyan")
    # Neck + Head
    fill_rect(small, 14, 19, 4, 4, "skin_shadow")
    fill_rect(small, 10, 8, 12, 12, "skin")
    # Hair
    fill_rect(small, 9, 5, 14, 5, "hair_dark")
    fill_rect(small, 9, 8, 2, 9, "hair_dark")
    fill_rect(small, 21, 8, 2, 9, "hair_dark")
    # Eyes + warm smile
    fill_rect(small, 12, 13, 2, 2, "night_ink")
    fill_rect(small, 18, 13, 2, 2, "night_ink")
    px(small, 12, 13, "white")
    px(small, 18, 13, "white")
    fill_rect(small, 14, 17, 4, 1, "skin_shadow")
    # Frame border
    draw = ImageDraw.Draw(small)
    draw.rectangle([0, 0, 31, 31], outline=P[bg_accent])
    portrait = small.resize((64, 64), Image.Resampling.NEAREST)
    portrait.save(OUT_DIR / filename)


def make_galata_tileset() -> None:
    """Create a 6x2 (96x32) 16x16 tile atlas for Galata Neon Rooftop."""
    img = Image.new("RGBA", (96, 32), P["transparent"])

    # (0,0): Rooftop terrace slate stone
    fill_rect(img, 0, 0, 16, 16, "stone_dark")
    for row in range(2):
        y = row * 8
        off = (row % 2) * 4
        for col in range(2):
            x = (col * 8 + off) % 16
            fill_rect(img, x, y, 7, 7, "stone_mid")
            fill_rect(img, x, y, 7, 1, "stone_light")
    px(img, 3, 5, "wet_magenta")
    px(img, 12, 12, "wet_cyan")

    # (1,0): Neon rooftop glass railing (solid collision edge)
    fill_rect(img, 16, 0, 16, 16, "water_deep")
    fill_rect(img, 16, 2, 16, 2, "stone_light")
    fill_rect(img, 16, 4, 16, 1, "neon_cyan")
    fill_rect(img, 16, 12, 16, 4, "stone_dark")
    for x in (17, 23, 30):
        fill_rect(img, x, 2, 2, 12, "stone_mid")
    px(img, 20, 8, "wet_cyan")
    px(img, 27, 9, "wet_magenta")

    # (2,0): Istanbul twilight night skyline backdrop
    fill_rect(img, 32, 0, 16, 16, "night_ink")
    fill_rect(img, 32, 10, 16, 6, "water_deep")
    # Distant silhouette towers with glowing amber/cyan windows
    fill_rect(img, 33, 6, 4, 10, "stone_dark")
    fill_rect(img, 38, 4, 5, 12, "stone_dark")
    fill_rect(img, 44, 7, 4, 9, "stone_dark")
    px(img, 34, 8, "amber_glow")
    px(img, 35, 11, "neon_cyan")
    px(img, 39, 6, "amber_warm")
    px(img, 41, 9, "neon_pink")
    px(img, 45, 9, "amber_glow")
    px(img, 36, 2, "white")
    px(img, 46, 3, "neon_cyan")

    # (3,0): Galata Tower base (warm stone + neon strip)
    fill_rect(img, 48, 0, 16, 16, "night_ink")
    fill_rect(img, 50, 0, 12, 16, "wall_brick")
    fill_rect(img, 51, 0, 10, 16, "wall_trim")
    fill_rect(img, 53, 3, 6, 7, "amber_warm")
    fill_rect(img, 54, 4, 4, 5, "amber_glow")
    fill_rect(img, 49, 13, 14, 2, "stone_light")
    fill_rect(img, 50, 15, 12, 1, "neon_pink")

    # (4,0): Galata Tower conical spire + cyan beacon
    fill_rect(img, 64, 0, 16, 16, "night_ink")
    fill_rect(img, 71, 1, 2, 3, "neon_cyan")
    for row in range(10):
        w = 2 + row
        x = 72 - w // 2
        fill_rect(img, x, 4 + row, w, 1, "stone_light" if row % 3 == 0 else "stone_mid")
    fill_rect(img, 66, 14, 12, 2, "amber_glow")
    px(img, 67, 13, "neon_pink")
    px(img, 76, 13, "neon_pink")

    # (5,0): Café string-light rooftop wood deck
    fill_rect(img, 80, 0, 16, 16, "wood_dark")
    for row in range(4):
        y = row * 4
        fill_rect(img, 80, y, 16, 3, "wood_mid")
        fill_rect(img, 80, y, 16, 1, "wood_light")
    px(img, 83, 2, "amber_glow")
    px(img, 90, 10, "wet_cyan")

    # (0,1): Metro / Tram Portal pad (cyan/magenta neon archway floor)
    fill_rect(img, 0, 16, 16, 16, "night_ink")
    fill_rect(img, 1, 17, 14, 14, "stone_dark")
    fill_rect(img, 2, 18, 12, 12, "water_mid")
    fill_rect(img, 2, 18, 12, 1, "neon_cyan")
    fill_rect(img, 2, 29, 12, 1, "neon_pink")
    fill_rect(img, 6, 21, 4, 6, "neon_mint")
    fill_rect(img, 7, 22, 2, 4, "white")

    # (1,1): Startup coding desk (dual-monitor cyan/pink)
    fill_rect(img, 16, 16, 16, 16, "transparent")
    fill_rect(img, 17, 23, 14, 7, "wood_dark")
    fill_rect(img, 18, 22, 12, 5, "wood_light")
    fill_rect(img, 18, 18, 5, 4, "night_ink")
    fill_rect(img, 19, 19, 3, 2, "neon_cyan")
    fill_rect(img, 25, 18, 5, 4, "night_ink")
    fill_rect(img, 26, 19, 3, 2, "neon_pink")

    # (2,1): Rooftop planter box with cozy warm fairy light
    fill_rect(img, 32, 16, 16, 16, "transparent")
    fill_rect(img, 34, 24, 12, 6, "wood_mid")
    fill_rect(img, 34, 24, 12, 1, "wood_light")
    fill_rect(img, 35, 19, 10, 5, "neon_mint")
    fill_rect(img, 37, 18, 6, 4, "water_cyan")
    px(img, 36, 20, "amber_glow")
    px(img, 42, 21, "neon_pink")

    # (3,1): Metro sign post beacon
    fill_rect(img, 48, 16, 16, 16, "transparent")
    fill_rect(img, 55, 22, 2, 10, "stone_light")
    fill_rect(img, 51, 17, 10, 5, "night_ink")
    fill_rect(img, 52, 18, 8, 3, "neon_cyan")
    fill_rect(img, 54, 18, 4, 3, "neon_pink")

    img.save(OUT_DIR / "galata_tiles.png")


def make_tuxedo_cat() -> None:
    """Create a 16x16 Istanbul tuxedo rooftop cat."""
    img = Image.new("RGBA", (16, 16), P["transparent"])
    fill_rect(img, 3, 14, 10, 1, "night_ink")
    fill_rect(img, 4, 8, 7, 6, "night_ink")
    fill_rect(img, 5, 10, 5, 4, "white")
    fill_rect(img, 11, 7, 2, 5, "night_ink")
    px(img, 12, 6, "white")
    fill_rect(img, 4, 4, 6, 4, "night_ink")
    px(img, 4, 3, "stone_light")
    px(img, 9, 3, "stone_light")
    px(img, 5, 6, "neon_cyan")
    px(img, 8, 6, "neon_cyan")
    img.save(OUT_DIR / "rooftop_cat.png")


def make_cay_cart() -> None:
    """Create a 16x16 glowing Turkish cay & espresso cart."""
    img = Image.new("RGBA", (16, 16), P["transparent"])
    # Shadow + wheels
    fill_rect(img, 2, 14, 12, 2, "night_ink")
    # Counter body
    fill_rect(img, 2, 7, 12, 7, "wood_dark")
    fill_rect(img, 3, 8, 10, 5, "apron")
    fill_rect(img, 2, 6, 12, 2, "wood_light")
    # Samovar / tulip cay glasses
    fill_rect(img, 4, 2, 4, 4, "amber_warm")
    fill_rect(img, 5, 3, 2, 2, "amber_glow")
    fill_rect(img, 10, 4, 2, 2, "neon_cyan")
    px(img, 6, 1, "white")  # steam
    # Tiny glowing stripe
    fill_rect(img, 3, 11, 10, 1, "amber_glow")
    img.save(OUT_DIR / "cay_cart.png")


def make_radial_light() -> None:
    """Create a 128x128 smooth white radial gradient for Godot PointLight2D."""
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cx = cy = (size - 1) / 2.0
    max_r = size / 2.0
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cy) / max_r
            val = max(0.0, 1.0 - d)
            intensity = int(round((val ** 2.2) * 255))
            img.putpixel((x, y), (255, 255, 255, intensity))
    img.save(OUT_DIR / "light_radial.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    make_tileset()
    make_galata_tileset()
    make_character("hero.png", "jacket", "neon_cyan", has_camera=True)
    make_character("barista_npc.png", "apron", "amber_glow", has_camera=False)
    make_character("kaan_npc.png", "stone_mid", "neon_pink", has_camera=False)
    make_cat()
    make_tuxedo_cat()
    make_cay_cart()
    make_portrait("portrait_hero.png", "neon_cyan", "jacket")
    make_portrait("portrait_barista.png", "neon_pink", "apron")
    make_portrait("portrait_kaan.png", "neon_mint", "stone_mid")
    make_radial_light()
    print(f"Generated starter Neo-Istanbul pixel assets in {OUT_DIR}")


if __name__ == "__main__":
    main()
