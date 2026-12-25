---
name: pixel-asset-qc
description: >-
  Use this skill when adding, slicing, generating, or importing 2D pixel art textures, tilesets,
  character sprites, or dialogue portraits for Neon Bosphorus to enforce 16x16 grids, crisp alpha,
  and Stardew-scale portrait dimensions.
---

# Pixel Art Asset QC & Pipeline

## Asset Rules
- **World tilesets:** Multiples of `16×16` pixels (`neo_istanbul_tiles.png`, etc.).
- **Characters & NPCs:** `16×16` or `16×24` per frame (or grid multiples for sprite sheets).
- **Dialogue Portraits:** `64×64` or `96×96` crisp integer-upscaled pixel art.
- **Lighting textures (`light_*.png`):** Smooth alpha gradients allowed (exempt from hard-alpha pixel checks).
- **Filtering:** Rely on Godot's project-wide `default_texture_filter=0` (Nearest).

## Running Automated QC
```bash
python3 .agents/skills/pixel-asset-qc/scripts/check_pixel_assets.py game/assets/textures
```

## Generating Custom Animated Sprites
For custom multi-action animated characters or props beyond the starter packs, this pipeline is compatible with [0x0funky/agent-sprite-forge](https://github.com/0x0funky/agent-sprite-forge) (`--resampler nearest --pixel-scale`, shared anchor registration, and Godot bundle export). Always pass generated outputs through `check_pixel_assets.py` before committing.
