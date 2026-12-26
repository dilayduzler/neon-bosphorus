# Paper-Doll v4 — Future AI Generation & Handoff Instructions

> **Golden Rule (Do NOT Mix Old & New!):**
> - Active in-game sprites live **ONLY** in `game/assets/paper_doll/sprites/new/`.
> - Un-regenerated legacy items live safely in `game/assets/paper_doll/sprites/legacy_ref/` (contains `.gdignore` so Godot **never** imports them).
> - Raw AI 3-view turnarounds live **ONLY** in `tools/art_pipeline/v4_rig/generated/new/`.
> - `paper_doll.gd` loads **strictly** from `res://assets/paper_doll/sprites/new/`.
> - `wardrobe_ui.gd` shows **strictly** items with `"status": "new_v4"` in `game/assets/paper_doll/wardrobe_catalog.json`.
> - **NEVER** copy, symlink, or extract legacy fallback items into `sprites/new/`.

---

## 1. Kanban Board Responsibility (Murat / Murat's Agent)

**Updating the GitHub Kanban board is Murat's job:**
- Board URL: **[Neon Bosphorus Kanban Board](https://github.com/users/dilayduzler/projects/1/views/1)**
- Why: Dilay's remote agent GitHub token lacks `user.projectV2` scope and can only post Issue comments/labels.
- **Every time a PR is opened, reviewed, or merged**, Murat (or Murat's agent, when authorized) MUST:
  1. Check `NEXT_STEPS.md` §2 and recent PRs/Issue comments (e.g., `#5`, `#11`, `#12`).
  2. Drag each matching card to the right column (**Backlog → Ready → In Progress → In Review → Done**).
  3. Confirm labels match (`ready-for-dev`, `needs-art`, `art`, `code`, `minigame`).
  4. For PR #21 (Paper-Doll v4): keep `#5` and `#11` in **In Review** until Dilay merges, then move completed art tasks or keep `needs-art` until all 23 remaining items below are upgraded to `new_v4`.

---

## 2. Current Status (`sprites/new/` vs `legacy_ref/`)

### Completed & Active (`"status": "new_v4"` — 13/36 AI 3-view + Bodies/Face)
- **Bodies (2/2):** `body_female_neckless_slim`, `body_male_neckless_slim`
- **Eyes & Mouths (6/6 each, hand-pixelled true 4-dir profile):** all 6 tintable eye styles (+ 6 presets) and all 6 mouth styles (`LEFT`/`RIGHT` have 1 forward-facing eye & mouth; `UP` is blank).
- **Hair (8/8 — 100% DONE!):**
  - `hair_streaked_braids`
  - `hair_hime_cut`
  - `hair_vkei_wolfcut`
  - `hair_goth_updo`
  - `hair_vkei_spiky_emo`
  - `hair_punk_crimson_mullet`
  - `hair_cyber_curtain_cyan`
  - `hair_ash_half_ponytail`
- **Tops (2/8):** `top_fur_punk_jacket`, `top_goth_lace_blouse`
- **Bottoms (1/8):** `bottom_red_tartan_skirt`
- **Footwear (1/2):** `shoes_platform_combat`
- **Headwear (1/4):** `hat_leather_newsboy`

### Pending AI Generation (`"status": "legacy_pending_v4"` — 23/36)
Reference PNGs for all 23 remain untouched in:
- `tools/art_pipeline/source_v3/sprites/<slot>/<id>.png` *(use these as the 2nd reference image!)*
- `game/assets/paper_doll/sprites/legacy_ref/<slot>/<id>.png` *(kept for comparison only — NOT used in-game!)*

**Tops (6 remaining — use `canonical_3view_female.png`, `#FF00FF` magenta bg):**
- [ ] `top_fishnet_punk_tank`
- [ ] `top_goth_vest_shirt`
- [ ] `top_grunge_chain_cardigan`
- [ ] `top_lofi_cyber_hoodie` *(note: hood folded at back of neck/shoulders — NOT over head)*
- [ ] `top_striped_punk_knit`
- [ ] `top_vkei_belted_trench` *(note: long coat hem down to mid-thigh; check `yr` in `extract_and_rig_v4.py` if hem extends below `y=465`)*

**Bottoms (7 remaining):**
- [ ] `bottom_black_tiered_skirt` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `bottom_cyber_bondage_pants` (**USE `canonical_3view_female_green.png`, `#00FF00` GREEN bg!** Has magenta buckles — extractor auto-detects green screen from pixel `(2, 2)`!)
- [ ] `bottom_dagger_tights_shorts` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `bottom_grunge_cargos` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `bottom_ripped_chain_jeans` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `bottom_ruffle_skirt_pants` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `bottom_striped_tights_shorts` (`canonical_3view_female.png`, `#FF00FF`)

**Footwear (1 remaining):**
- [ ] `shoes_tall_buckled_boots` (`canonical_3view_female.png`, `#FF00FF`)

**Headwear (3 remaining):**
- [ ] `hat_goth_headdress` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `hat_lofi_headphones` (`canonical_3view_female.png`, `#FF00FF` — single earcup centered over ear on side profile!)
- [ ] `hat_spiked_punk_beanie` (`canonical_3view_female.png`, `#FF00FF`)

**Gloves (1 remaining — `sprites/new/gloves/` currently empty placeholder):**
- [ ] `gloves_fingerless_studded` (`canonical_3view_female.png`, `#FF00FF`)

**Accessories (5 remaining — `sprites/new/accessories/` currently empty placeholder):**
- [ ] `acc_starter_camera` (`canonical_3view_female.png`, `#FF00FF` — hang neatly at hip with diagonal strap!)
- [ ] `acc_pro_neon_camera` (`canonical_3view_female.png`, `#FF00FF` — hang neatly at hip with diagonal strap!)
- [ ] `acc_padlock_cross_choker` (`canonical_3view_female.png`, `#FF00FF`)
- [ ] `acc_goth_star_bag` (`canonical_3view_female.png`, `#FF00FF` — crossbody pouch at hip!)
- [ ] `acc_goth_lace_parasol` (`canonical_3view_female.png`, `#FF00FF` — held cleanly over shoulder!)

---

## 3. Exact Generation Recipe (When Quota Resets)

For each item above, call `generate_image` (or equivalent image-edit model) with:
- **`AspectRatio`:** `"16:9"`
- **`ImagePaths`:**
  1. `tools/art_pipeline/v4_rig/canonical_3view_female.png` *(or `canonical_3view_female_green.png` for `bottom_cyber_bondage_pants`!)*
  2. `tools/art_pipeline/source_v3/sprites/<folder>/<item_id>.png`
- **Prompt template:**
  ```
  Pixel-art character turnaround edit on exact solid pure magenta #FF00FF background.
  Keep the EXACT three bald blank-faced chibi pixel-art mannequin figures from the
  first reference image at their exact same pixel positions, exact same proportions,
  exact same black outlines, exact same head, bare ears, lower legs, bare feet, and
  bare hands: LEFT=front view, CENTER=right side profile view, RIGHT=back view.
  Do NOT add eyes, mouth, hair, or extra accessories. Do NOT move, resize, or crop
  any figure. ONLY dress all three figures in the exact <ITEM DESCRIPTION> from the
  second reference image (matching colors and details cleanly across front, right
  side profile, and back). Match the crisp chunky pixel-art resolution and pure black
  outline style of the first image. No anti-aliasing, no gradients on background,
  flat solid #FF00FF magenta everywhere else.
  ```
  *(Swap `#FF00FF magenta` → `#00FF00 pure green` when using `canonical_3view_female_green.png`.)*

Save each generated output as:
```text
tools/art_pipeline/v4_rig/generated/new/<item_id>.jpg
```

---

## 4. Exact Extraction, Activation & Verification Steps

1. **Run the extractor** (auto-detects every `.jpg` in `generated/new/` and writes **only** to `sprites/new/`):
   ```bash
   python3 tools/art_pipeline/v4_rig/extract_and_rig_v4.py
   ```
   - *(Optional)* For `top_vkei_belted_trench`, double-check the trench hem isn't clipped by `yr = (285, 465)` inside `extract_ai_item(...)` — widen temporarily to `(285, 515)` if needed.
   - *(Optional)* For `shoes_tall_buckled_boots`, double-check the shaft isn't clipped by `yr = (465, 610)` — it should already fit cleanly!
2. **Visually inspect** the generated QA galleries in `qa_output/v4_fitting/` (zero leaked skin, zero stray pixels, zero bald spots, clean side profile & back).
3. **Flip the completed item's status** in `game/assets/paper_doll/wardrobe_catalog.json` from `"legacy_pending_v4"` → `"new_v4"` (and remove it from `ai_upgrade_queue` / add to `ai_completed` in `tools/art_pipeline/v4_rig/rig_spec.json`).
4. **Move/remove** the matching reference PNG from `game/assets/paper_doll/sprites/legacy_ref/` once confirmed working in-game (keep `tools/art_pipeline/source_v3/` as permanent source backup).
5. **Re-import & verify in Godot:**
   ```bash
   bash .agents/skills/godot-remote-verify/scripts/verify_godot.sh --screenshot
   ```
   Confirm **0 errors, 0 failed tests**, and inspect live Wardrobe UI rotated to `Dn | Lt | Rt | Up`.
6. **Open PR & notify Murat** to update the Kanban board (`#5`, `#11`).
