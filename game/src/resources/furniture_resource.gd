class_name FurnitureResource
extends Resource
## Typed definition for a grid-snapped, moveable piece of room furniture.
## Single source of truth for tile footprint, collision, layer, placeholder art,
## and attached interaction behavior.

enum PlacementLayer {
	FLOOR_SOLID, ## Blocks player/pet walking; can sit ON TOP of RUG tiles
	RUG,         ## Walkable floor decor; FLOOR_SOLID items can sit on top
	WALL_DECOR,  ## Future wall-mounted posters/signs/shelves
	TABLETOP,    ## Future small props resting on tables
}

@export var id: String = ""
@export var display_name: String = ""
@export var footprint: Vector2i = Vector2i(1, 1)
@export var placement_layer: PlacementLayer = PlacementLayer.FLOOR_SOLID
@export var can_rotate: bool = true
@export var blocks_walk: bool = true
@export var supports_tabletop: bool = false

## Placeholder rendering (swapped for final pixel art sprites later with ZERO layout changes)
@export var fill_color: Color = Color(0.45, 0.30, 0.24, 1.0)
@export var border_color: Color = Color(0.14, 0.10, 0.14, 1.0)
@export var accent_color: Color = Color(0, 0, 0, 0)
@export var is_rounded: bool = false
@export var has_pillow: bool = false
@export var visual_overhang_px: int = 12 ## Extra upward height above solid footprint for 2.5D depth

## Attached interaction (moves automatically with the object!)
@export var interaction_kind: String = "" ## "", "coding", "sleep", "wardrobe", "fridge", "wip", "lamp"
@export var prompt_label: String = ""
@export var wip_message: String = ""


func get_rotated_footprint(rot: int) -> Vector2i:
	if (rot % 2) != 0 and can_rotate:
		return Vector2i(footprint.y, footprint.x)
	return footprint
