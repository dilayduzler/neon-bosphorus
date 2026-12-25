#!/usr/bin/env python3
"""Automated Pixel Art QC for Neon Bosphorus textures.

Checks:
- All PNG files open cleanly as RGBA/RGB images.
- World tiles/sprites/portraits follow multiples of 8px (16x16 tiles, 16x24 chars, 64x64/96x96 portraits).
- Pixel-art PNGs (excluding smooth light_*.png gradients) have crisp binary alpha (no semi-transparent halo mush).
"""

from __future__ import annotations

import sys
from pathlib import Path
from PIL import Image


def check_dir(tex_dir: Path) -> int:
    if not tex_dir.exists():
        print(f"ERROR: Texture directory not found: {tex_dir}", file=sys.stderr)
        return 2

    pngs = sorted(tex_dir.rglob("*.png"))
    if not pngs:
        print(f"WARNING: No PNG files found under {tex_dir}")
        return 0

    errors = 0
    for path in pngs:
        try:
            with Image.open(path) as img:
                w, h = img.size
                if w % 8 != 0 or h % 8 != 0:
                    print(f"[FAIL] {path.name}: dimensions {w}x{h} are not a multiple of 8px")
                    errors += 1
                    continue

                if path.name.startswith("portrait_") and (w, h) not in {(64, 64), (96, 96)}:
                    print(f"[FAIL] {path.name}: portrait must be 64x64 or 96x96, got {w}x{h}")
                    errors += 1
                    continue

                if not path.name.startswith("light_") and img.mode in ("RGBA", "LA"):
                    alpha = img.getchannel("A")
                    alpha_values = alpha.get_flattened_data() if hasattr(alpha, "get_flattened_data") else alpha.getdata()
                    semi = sum(1 for a in alpha_values if 0 < a < 255)
                    if semi > 0:
                        print(f"[FAIL] {path.name}: {semi} semi-transparent halo pixels found in pixel art")
                        errors += 1
                        continue

                print(f"[PASS] {path.name} ({w}x{h}, {img.mode})")
        except Exception as exc:
            print(f"[FAIL] {path.name}: could not read PNG ({exc})")
            errors += 1

    print(f"Pixel QC checked {len(pngs)} texture(s), {errors} error(s).")
    return 1 if errors else 0


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("game/assets/textures")
    raise SystemExit(check_dir(target))
