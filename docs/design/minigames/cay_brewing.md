# Minigame: Çay Brewing — *Tavşan Kanı*

- **Status:** `READY_FOR_DEV`
- **ID:** `cay_brewing`
- **GitHub Issue:** `#12` *(Separate Kanban Card: **Minigame — Çay Brewing (Tavşan Kanı)**)*
- **Zone / Station:** `apartment` → existing `sink_cay` (`game/src/world/apartment.gd`, currently `"wip"`)
- **InputMode:** `GameState.InputMode.CAY_BREWING` *(new enum value so clock/hunger pause during brewing)*
- **Viewport Budget:** `640×360` safe zone (`ox = floor((W - 640) / 2)`) + **`860×360` ultrawide support** (`21:9` `3440×1440` @ `×4` integer scale via `window/stretch/aspect="expand"`)
- **Playable Standalone Demo:** [`tools/prototypes/cay_brewing_demo.html`](../../../tools/prototypes/cay_brewing_demo.html) *(zero dependencies — open directly in any browser; includes `AUTO / 21:9 / 16:9` toggle and `FULLSCREEN`)*

---

## 1. Pitch & Cozy Fantasy
> A tactile midnight Turkish tea ritual on your Neo-Istanbul kitchen counter overlooking the rain-streaked Bosphorus Bridge, Galata Tower, and Sakura Crescent Moon. Every physical prop—stove, *suluk*, *demlik*, trivet, *ince belli* tulip glass, and sugar bowl—stays visible together across smooth animated transitions.

---

## 2. Entry, Controls & Exit
- **Entry:** Interact (`[E]`) at `sink_cay` → emits `EventBus.cay_minigame_requested()` → sets `GameState.InputMode.CAY_BREWING`.
- **Controls (single-button hold-and-release + optional sugar):**
  - **Hold `[SPACE]` (or left mouse / touch):** Heat kettle (`STEEP`), pour dark concentrate (`POUR_DEM`), pour hot water (`POUR_WATER`).
  - **`[E]` (or click sugar bowl / `+CUBE` button):** Drop optional sugar cubes in `SUGAR` phase.
  - **`[SPACE]` / `[ENTER]` in `SUGAR`:** Drink immediately (works at `0` cubes for *Şekersiz* or after adding cubes for *Şekerli*).
  - **`[ESC]`:** Reset / cancel cleanly without state changes and restore `GameState.InputMode.EXPLORE`.
- **Input Safety:** Ignore `echo`/`repeat` key presses; ignore hold starts during `TRANS_*` glide beats (`must_release_before_hold = true` across transitions); require `>= 0.03` progress before releasing advances out of `POUR_DEM` / `POUR_WATER` (guards accidental zero-second taps).
- **Duration:** `~12–18 seconds` per brew.

---

## 3. Core Gameplay Loop (Continuous Counter Diorama — No Disappearing Props)

All props remain rendered on the full-width counter (`COUNTER_Y = 234`) from `IDLE` through `RECEIPT`:
- **Heat Gauge (`ox + 36`):** Vertical mercury thermometer; when **`Steam Fog` is ON** (default), billowing pixel steam obscures the top `34%` (`>= 0.66`) so the player reads the **kettle rattle, lid bounce, flame glow, and simmer audio** instead of staring purely at numbers.
- **Stove + *Suluk* + *Demlik* (`ox + 168`):** Double teapot facing right toward the tulip glass; cork/neon **trivet pad (`ox + 286`)** holds the *demlik* during water pouring.
- ***İnce Belli* Tulip Glass on Saucer (`ox + 408`):** Always visible; liquid color shifts live from pale *açık* → warm amber → glowing ruby (*Tavşan Kanı*) → dark opaque *zift*.
- **Sugar Bowl + Cubes + Silver Spoon (`ox + 544`):** Always visible; pulses in `SUGAR` phase, arcs cubes into the glass with splash + spoon hopping over to stir.
- **Ultrawide Wings (`W >= 740`, e.g. `860×360`):** Left shelf (`RİZE ÇAY` tin, mugs, hanging monstera); right wall (neon `"ÇAY"` sign, striped towel).

### State Machine & Buffered Eased Transitions (`smoothstep`)
```text
IDLE -> STEEP -> TRANS_TO_DEM (0.65s) -> POUR_DEM -> TRANS_TO_WATER (0.70s)
     -> POUR_WATER -> TRANS_TO_SUGAR (0.60s) -> SUGAR -> RECEIPT
```
1. **`TRANS_TO_DEM` (`0.65s`):** Stove dims, `"STEEP LOCKED!"` banner pops; **only the top *demlik*** lifts off the *suluk* and glides to pour above the glass while *suluk* stays on the burner.
2. **`TRANS_TO_WATER` (`0.70s`):** *Demlik* glides down to the trivet pad while the **bottom *suluk*** lifts off the burner and glides to pour above the glass. Both pots and the half-filled glass remain visible.
3. **`TRANS_TO_SUGAR` (`0.60s`):** *Suluk* returns to the burner, *demlik* hops back atop *suluk* to reassemble the *çaydanlık*, and the sugar bowl pulses.
4. **`SUGAR` (Optional — Zero Penalty Either Way):**
   - `0` cubes → *Şekersiz — Dilay's way*
   - `1` cube → *Tek şeker — classic balance*
   - `2` cubes → *Çift şeker — Murat's way*
   - `3+` cubes → *Şerbet joke!*

---

## 4. Exact Tunable `CONFIG` Constants (1-to-1 with Prototype)

| Constant | Value | Meaning |
| :--- | :--- | :--- |
| `TRANS_TO_DEM_DUR` | `0.65` | *Demlik* glide duration (s) |
| `TRANS_TO_WATER_DUR` | `0.70` | *Demlik* → trivet / *Suluk* → glass glide (s) |
| `TRANS_TO_SUGAR_DUR` | `0.60` | Kettle reassembly duration (s) |
| `STEEP_RATE` / `STEEP_HOT_RATE` | `0.38` / `0.52` | Heat rise/s (accelerates above `0.72`) |
| `STEEP_SWEET_MIN..MAX` | `0.72..0.89` | Sweet steep range (`< 0.58` = *Çiğ* fail; `>= 1.0` = boil-over scald) |
| `STEAM_FOG_START` | `0.66` | Top `34%` of gauge obscured by pixel steam when enabled |
| `DEM_RATE` / `DEM_OVERFLOW` | `0.42` / `0.78` | Concentrate pour rate/s & overflow scald threshold |
| `DEM_GUIDE_MIN..MAX` | `0.34..0.46` | Tulip waist guide bracket (`DEM`) |
| `WATER_RATE` | `0.48` | Hot water pour rate/s (`>= 1.0` total = overflow scald) |
| `FILL_SWEET_MIN..MAX` | `0.82..0.94` | *Dudak payı* lip margin (`LIP`, `< 0.70` = Half Cup fail) |
| `RATIO_SWEET_MIN..MAX` | `0.35..0.50` | *Tavşan Kanı* `dem / total_fill` ratio |
| `RATIO_WEAK_MAX` / `RATIO_ZIFT_MIN` | `0.22` / `0.62` | `< 0.22` = *Açık* fail; `> 0.62` = *Zift* fail |

---

## 5. Strict 3-Tier Grading
- **`FAIL` (Scald):** Boil-over (`steep >= 1.0`) or glass overflow (`dem >= 0.78` or `total_fill >= 1.0`) — immediate splash puddle on counter + screen shake + angry hiss.
- **`FAIL` (Bad Brew):** *Çiğ / Lukewarm* (`steep < 0.58`), *Half Cup* (`total_fill < 0.70`), *Açık* (`ratio < 0.22`), or *Zift* (`ratio > 0.62`).
- **`PASS` (*İdare Eder*):** Drinkable cup outside one or more sweet bands (displays concrete coaching hint, e.g. `STEEP LONGER`, `MORE DEM`, `LEAVE LIP`).
- **`CRISP` (*Tavşan Kanı!*):** `steep` in `[0.72, 0.89]` **AND** `ratio` in `[0.35, 0.50]` **AND** `total_fill` in `[0.82, 0.94]` — golden pixel halo + sparkles + fanfare.

---

## 6. Economy / Skill Integration (Decoupled for v1!)
> **Intentionally deferred in v1 prototype per Murat:** Economy cost, energy/HP/hunger restoration, anti-spam cooldowns, and Brewing Skill XP are left out of this spec so the core tactile ritual can be implemented and tuned cleanly first.

Recommended future wiring hooks once v1 feel is approved:
- `EventBus`: add `signal cay_minigame_requested()`
- `GameState`: add `InputMode.CAY_BREWING` and optional stub `complete_cay_brew(tier: String, scalded: bool)`
- `apartment.gd`: swap `sink_cay` `interaction_kind` from `"wip"` → `"cay_brew"`
- Optional later tie-in: `CRISP` brew grants temporary **Hot Çay Buff** (wider Coding `git push` zone + steadier camera sway in `#9`).

---

## 7. Visual & Godot Port Notes
- Target script: `game/src/ui/cay_minigame.gd` (`CanvasLayer`, `layer = 18`).
- Use crisp integer pixel rendering (`Nearest` filter, `0` smooth Bezier/Flash gradients, chunky `#0c0818` outlines, Sakura-Moon palette `#120a24`, `#1d1336`, `#ff3c8c`, `#ff99c8`, `#45f0ff`, `#ffd166`, `#5ef2b3`).
- Consider updating `game/project.godot` `window/stretch/aspect="expand"` (currently `"keep"`) so **21:9 `3440×1440`** displays expand edge-to-edge to `860×360` @ exact `×4` integer scale with zero black bars.
- **No external pixel art sprites required for v1** (procedural `_draw()` / `ColorRect` pixel layers work out of the box; Dilay can swap final art sprites later).

---

## 8. Acceptance Checks (for `run_tests.gd`)
- [ ] `CayMinigame` script instantiates headlessly and pauses survival drain via `GameState.InputMode.CAY_BREWING`.
- [ ] All counter props (*suluk*, *demlik*, tulip glass, sugar bowl) remain visible across every phase (`STEEP` → `POUR_DEM` → `POUR_WATER` → `SUGAR` → `RECEIPT`).
- [ ] Holding `[SPACE]` across a `TRANS_*` phase never auto-starts the next pour phase.
- [ ] Grading returns `CRISP` only when all three sweet windows are hit, `FAIL` on scald/out-of-bounds ratios, and `PASS` otherwise — regardless of sugar cube count (`0` vs `1–2`+).
- [ ] Pressing `[ESC]` restores `GameState.InputMode.EXPLORE` cleanly with no stuck state.
