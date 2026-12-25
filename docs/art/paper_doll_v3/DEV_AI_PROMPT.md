# Prompt for Your Development AI (v3 — Copy-Paste)

I am building a 2D pixel-art life-sim RPG called **Neon Bosphorus** (native resolution `640x360`, integer-scaled, Nearest-Neighbor filtering, zero blur).

Implement a **Modular Paper-Doll Character & Wardrobe System (v3)** with this exact architecture:

1. **Slim Neckless Low-Res Sprite Format:**
   - Every character part is a standalone transparent PNG strip of 4 idle directions (`down`, `left`, `right`, `up`) at `32x44` per frame (`128x44` total per strip), anchored at the feet `(16, 41)` with zero neck gap (chin sits directly on shoulders at `y=19`).
   - Render all active layers at the exact same `(x, y)` with `imageSmoothingEnabled = false` / Nearest-Neighbor filtering.

2. **Blank-Face Bases + 2-Layer Runtime Changeable Eye Colors:**
   - Both `body_female_neckless_slim` and `body_male_neckless_slim` have blank faces.
   - Eyes are split into two layers: `eyes_base` (lashes, sclera, white shine) and `eyes_iris` (white/greyscale iris mask).
   - Multiply/tint `eyes_iris` at runtime using the player's chosen `eye_color` hex code (from `eye_colors` in `wardrobe_catalog.json` or a hex picker) so every eye shape works with every color automatically.

3. **Direction-Aware Z-Order:**
   - Down / Left / Right: `hair_back (10)` -> `body (20)` -> `eyes_base (21)` -> `eyes_iris (22)` -> `mouth (23)` -> `tights (25)` -> `footwear (30)` -> `bottom (40)` -> `top (50)` -> `gloves (55)` -> `accessory_body (60)` -> `hair_front (70)` -> `headwear (80)`.
   - Up (Back View): Hide `eyes_base`, `eyes_iris`, and `mouth`, and shift `hair_back` to `z=65` so long hair drapes over jackets and coats.

4. **Unisex Wardrobe & Mirror UI:**
   - Load all 48 items and 8 eye color presets from `wardrobe_catalog.json`.
   - Build a Character Creator & Bedroom Mirror modal with tabs for `Body`, `Eyes + Eye Color`, `Mouth`, `Hair`, `Top`, `Bottom`, `Footwear`, `Headwear`, `Gloves`, and `Accessories`, with a live 4-direction preview and save-file persistence.
   - Use grid-based frame indexing (`hframes`/`vframes`) so walking rows can be added later without refactoring the wardrobe system.
