# Neon Bosphorus — Modular Paper-Doll System (v3: Slim Neckless 32x44 + Changeable Eye Colors)

## What Changed in v3
- **Slim Neckless Chibi Proportions (`32x44` per frame, `128x44` 4-dir idle strip):** Head/chin rests directly on shoulders (`y=19`) with zero visible neck gap. Both Female and Male bases share this exact narrow, dainty pixel density.
- **2-Layer Runtime Changeable Eye Colors:** Instead of exporting 48 separate eye PNGs, each eye shape uses:
  1. `eyes_base` (`z=21`): lashes, dark outline, sclera, and white shine highlight.
  2. `eyes_iris` (`z=22`): pure white/light-grey shaded iris mask multiplied/tinted at runtime by any hex color from `eye_colors` (or a custom color picker).
- **Slim-Fitted Wardrobe:** Tops, collars, skirts, pants, and boots are tightened to hug the narrow `x=11..20` torso/leg zone.

## Complete Layer Z-Order
- `z=10` `hair_back` (shifts to `z=65` in UP/back view)
- `z=20` `body` (slim neckless blank-face Female or Male mannequin)
- `z=21` `eyes_base` (hidden in UP/back view)
- `z=22` `eyes_iris` (tinted by `eye_color` hex; hidden in UP/back view)
- `z=23` `mouth` (hidden in UP/back view)
- `z=25` `tights`
- `z=30` `footwear`
- `z=40` `bottom`
- `z=50` `top`
- `z=55` `gloves`
- `z=60` `accessory_body`
- `z=70` `hair_front`
- `z=80` `headwear`
