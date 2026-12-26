# Room Grid Physics, Collisions & Moveable Furniture Spec

- **Status:** `DRAFT` *(for Dilay's review alongside tomorrow's bedroom layout & UI/UX design)*
- **Related Issues:** [#4](https://github.com/dilayduzler/neon-bosphorus/issues/4), [#11](https://github.com/dilayduzler/neon-bosphorus/issues/11)
- **Target Engine:** Godot **4.8-stable** (`TileMapLayer` + `StaticBody2D` + `CharacterBody2D`)
- **Inspiration:** *Stardew Valley* / *Animal Crossing* / classic 2.5D top-down pixel RPGs

---

## 1. Why the Current Apartment Feels Wrong (Audit Findings)

Based on inspecting [`game/src/world/apartment.gd`](../../game/src/world/apartment.gd), [`game/src/player/player.gd`](../../game/src/player/player.gd), and [`game/scenes/player.tscn`](../../game/scenes/player.tscn):

1. **No tile grid:** Furniture is placed at arbitrary pixels (`Vector2(96, 232)`, `Vector2(422, 204)`, `Vector2(544, 272)`) with hand-guessed collider boxes that don't match the tabletop or a real grid.
2. **Wrong physics mode on player:** `player.gd` does not set `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING` (Godot's default is platformer `MOTION_MODE_GROUNDED`).
3. **Misaligned Y-sort origin:** In `player.tscn`, the `Player` root sits at `(0, 0)` while `PaperDoll` and `CollisionShape2D` sit at `(0, 18)`. `RoomYSort` sorts by the wrong point, making the player overlap furniture weirdly.
4. **Disconnected interactables:** `CodingDeskSpot` (`Vector2(126, 256)`) and `CozyBedSpot` (`Vector2(490, 268)`) are separate static invisible nodes — if furniture moves, the `[E]` trigger stays behind on the empty floor.
5. **No pet/prop uniformity:** `LofiCat` (`Mochi`) has an interaction `Area2D` but no `StaticBody2D` collision, so the player walks straight through her.
6. **Oversized circle interaction:** `InteractArea` is a `CircleShape2D(radius=40)` picking nearest node regardless of facing direction — instead of *Stardew Valley*'s facing-tile selector.

---

## 2. Core Design: Stardew-Style Tile Grid (`32×32` px)

Viewport is **`640×360`**. Using a **`32×32` px logical tile grid** gives **`20 cols × 11 rows`** (clean integer math, easy to see & snap while decorating):
- **Wall / Window band:** rows `0..5` (`y = 0..191`) — back window + optional wall-decor slots.
- **Walkable Bedroom Floor:** cols `1..18`, rows `6..10` (`y = 192..351`, exact bounds finalized in tomorrow's room plan!).
- **Single Source of Truth:** Every piece of furniture is stored by **grid cell `origin: Vector2i`**, **rotation `rot: int`**, and **tile footprint `footprint: Vector2i`** — *never* raw pixel guesses.

```gdscript
# Pixel footprint rect derived strictly from grid coordinates:
func cell_to_world_rect(origin: Vector2i, footprint: Vector2i) -> Rect2:
    return Rect2(Vector2(origin * TILE_SIZE), Vector2(footprint * TILE_SIZE))
```

---

## 3. 2.5D Foot-Only Collisions & Y-Sorting (Walk *Behind* Tall Objects, Never *On* Them!)

In *Stardew Valley*, every object splits into two parts:
1. **Solid Footprint (`StaticBody2D`):** Exact bottom `w × h` tiles on the floor (e.g., a `2×1` desk blocks **2 full tiles** = `64×32` px; a `2×2` bed blocks **4 full tiles** = `64×64` px). You can **never** stand on top of the desk or clip inside its corners.
2. **Visual Overhang (`Sprite2D`):** Tall art (monitor, bookshelf top, headboard, plant leaves) extends **upward** above the solid base tiles.

**Two golden rules make Y-sorting flawless:**
- **Anchor every `Node2D` (furniture AND `Player`) at the bottom-center of its footprint / soles.** Move `Player`'s `PaperDoll` & foot `CollisionShape2D` so `Player.position` *is* her soles!
- **Player collider is slightly smaller than 1 tile** (`20×12` px inside a `32×32` tile, centered at her feet) so sliding along a `2`-tile desk or walking through a `1`-tile gap feels silky smooth instead of snagging on pixel corners.

---

## 4. Placement Layers & `FurnitureResource` (`.tres`)

Create a typed `FurnitureResource` (`game/src/resources/furniture_resource.gd`):

```gdscript
enum PlacementLayer {
    FLOOR_SOLID,  # Desk, bed, bookshelf, nightstand, speaker, plant, chair (blocks walk)
    RUG,          # Persian rug (walkable; FLOOR_SOLID can sit ON TOP of rugs)
    WALL_DECOR,   # Posters, neon signs, wall shelves (snaps to wall rows only)
    TABLETOP,     # Lamp, teacup, laptop, camera (snaps onto tabletop surfaces only)
}

@export var id: String = ""
@export var display_name: String = ""
@export var texture: Texture2D
@export var footprint: Vector2i = Vector2i(1, 1) # e.g. Desk=(2,1), Bed=(2,2), Rug=(4,3)
@export var placement_layer: PlacementLayer = PlacementLayer.FLOOR_SOLID
@export var can_rotate: bool = false
@export var blocks_walk: bool = true
@export var supports_tabletop: bool = false
@export var interaction_kind: int = 0            # 0=none, 1=coding, 2=sleep, 3=wardrobe, 4=dialogue
@export var prompt_label: String = ""
@export var sprite_anchor_offset: Vector2 = Vector2.ZERO
```

*(When rotated 90°/270°, effective footprint flips cleanly: `Vector2i(footprint.y, footprint.x)`.)*

---

## 5. Exact Tile Validation Rules (`can_place`)

A **`2×1` table can ONLY be placed on 2 contiguous free tiles** — enforced by one shared occupancy grid (`Dictionary` mapping `layer -> { Vector2i: instance_id }`):

```gdscript
func can_place(res: FurnitureResource, origin: Vector2i, rot: int, ignore_id: String = "") -> bool:
    var fp: Vector2i = get_rotated_footprint(res, rot)
    for dy: int in range(fp.y):
        for dx: int in range(fp.x):
            var cell: Vector2i = origin + Vector2i(dx, dy)
            # 1. Room bounds & matching TileMapLayer custom data
            if not _cell_matches_layer(cell, res.placement_layer):
                return false
            # 2. Cannot overlap another item on the SAME layer
            var existing: String = occupancy[res.placement_layer].get(cell, "")
            if not existing.is_empty() and existing != ignore_id:
                return false
            # 3. Never trap the player inside solid furniture
            if res.blocks_walk and cell == _world_to_cell(player.global_position):
                return false
            # 4. Never block doorway / bed wake-up protected cells
            if res.blocks_walk and protected_cells.has(cell):
                return false
    return true
```

### Moveable Furniture UX (Edit Room Mode — Design Option for Tomorrow)
- Toggle **Build / Arrange Mode** (e.g., `[B]` key or button in the Hub menu).
- Clicking / selecting a placed piece picks it up into a **ghost preview** snapped to the tile grid (`ignore_id = moved_item.id` so it can shift cleanly by 1 tile!).
- Highlight every tile in the footprint:
  - **Cyan / Green:** all tiles valid — click / `[E]` to place, commit occupancy + rebuild `StaticBody2D` + autosave.
  - **Red:** at least 1 tile blocked / off-floor / overlapping doorway / player standing on it — placement blocked!
- **`[R]`:** rotate `90°` (if `can_rotate`).
- **`[ESC]` / Right-click:** cancel and restore the item to its previous cell untouched.

---

## 6. Collision Layer & Mask Table (Godot 4.8)

| Bit / Layer | Name | Collides With (Mask) | Used By |
| :--- | :--- | :--- | :--- |
| **Layer 1** (`1`) | `world_walls` | — | Outer room walls (`TileMapLayer` physics layer 0) |
| **Layer 2** (`2`) | `furniture_solid` | — | Every `FLOOR_SOLID` `StaticBody2D` (auto-sized from `footprint * 32`) |
| **Layer 3** (`4`) | `player` | `1 \| 2 \| 4` (walls + furniture + NPCs) | `Player` (`CharacterBody2D`, `MOTION_MODE_FLOATING`) |
| **Layer 4** (`8`) | `npcs_pets` | `1 \| 2 \| 3` | Mochi, NPCs (never clip through furniture or player) |
| **Layer 5** (`16`) | `interactables` | — (`Area2D` monitor only) | Attached **as child of each furniture node** so it moves automatically |

---

## 7. Stardew-Style Facing-Tile Interaction

Instead of a giant `CircleShape2D(40)` picking random nearby nodes:
1. Compute the **target cell** directly in front of the player's facing direction:
   ```gdscript
   var target_cell: Vector2i = player_cell + facing_dir_vec # down=(0,1), up=(0,-1), left=(-1,0), right=(1,0)
   ```
2. Query `occupancy[FLOOR_SOLID].get(target_cell, "")` (plus check `npcs_pets` at `target_cell`!).
3. If an interactable furniture piece occupies `target_cell`, show a crisp tile highlight + `[E] <prompt>` label right over that object.
4. When the furniture moves from `(2, 7)` to `(12, 7)`, its occupancy entries move too — **zero hardcoded interact coordinates, zero stale prompts!**

*(Optional polish: allow mouse-hover selection on adjacent 8 tiles so laptop/trackpad players can click directly like Stardew!)*

---

## 8. Save/Load Integration (`GameState.save_game()`)

Store room layouts cleanly as data — no pixel positions:
```json
"room_layouts": {
  "apartment": [
    { "id": "coding_desk", "cell": [2, 6], "rot": 0 },
    { "id": "desk_chair",  "cell": [3, 7], "rot": 0 },
    { "id": "cozy_bed",    "cell": [16, 7], "rot": 0 },
    { "id": "persian_rug", "cell": [8, 7], "rot": 0 }
  ]
}
```

---

## 9. Starting Footprint Proposal (For Tomorrow's Room Plan Review)

Based on existing PNG sizes in `game/assets/sprites_v2/`:

| Object | PNG Size | Proposed Footprint (`32px` tile) | Layer | Walkable? | Supports Tabletop? |
| :--- | :---: | :---: | :--- | :---: | :---: |
| `obj_coding_desk` | `128×96` | **`3×1`** (or **`2×1`** trimmed) | `FLOOR_SOLID` | No | Yes |
| `obj_desk_chair` | `64×80` | **`1×1`** | `FLOOR_SOLID` | No *(future: sit!)* | No |
| `obj_bookshelf` | `88×120` | **`2×1`** | `FLOOR_SOLID` | No | No |
| `obj_vinyl_cabinet` | `80×88` | **`2×1`** | `FLOOR_SOLID` | No | Yes |
| `obj_speaker` | `56×72` | **`1×1`** | `FLOOR_SOLID` | No | No |
| `obj_bed` | `112×112` | **`2×2`** (or `2×3`) | `FLOOR_SOLID` | No | No |
| `obj_nightstand` | `56×72` | **`1×1`** | `FLOOR_SOLID` | No | Yes |
| `obj_monstera_plant` | `80×96` | **`1×1`** | `FLOOR_SOLID` | No | No |
| `obj_persian_rug` | `192×160` | **`4×3`** | `RUG` | **Yes** | No |
| `obj_cat_mochi` | `64×48` | **`1×1`** | `npcs_pets` | No *(blocks gently)* | No |

---

## 10. Headless Test Plan (When Implemented)

Add to `game/tests/run_tests.gd`:
1. `2×1` desk **succeeds** on 2 free contiguous floor tiles.
2. `2×1` desk **fails** on a `1`-tile gap next to a wall or bed.
3. `2×1` desk **fails** if overlapping another `FLOOR_SOLID` item.
4. `2×1` desk **succeeds** on top of a `RUG` layer tile.
5. Solid item **fails** if dropped on the player's current cell or a `protected_cells` doorway tile.
6. Moving a `2×1` desk by 1 tile updates occupancy, `StaticBody2D` position, AND facing-tile `[E]` interaction cell together.
7. `Player` has `MOTION_MODE_FLOATING` and collides solidly against desk `StaticBody2D` (cannot enter/stop inside its footprint).
8. `save_game()` / `load_game()` restores placed furniture cells & rotations identically.
