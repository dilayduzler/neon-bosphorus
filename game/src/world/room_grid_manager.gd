extends RefCounted
## Stardew-style 32x32 tile occupancy grid & BFS pathfinder for the starter apartment.
## Enforces exact multi-tile footprints (e.g., 3x1 desk ONLY fits on 3 free contiguous tiles),
## doorway/exit protection, layer rules (FLOOR_SOLID can sit over RUG), and dynamic cat nav.

const FurnitureRes = preload("res://src/resources/furniture_resource.gd")

const TILE_SIZE: int = 32

## Total canvas footprint matching the starter room sketch:
## Main room: 16x12 tiles (cols 0..15, rows 0..11)
## Kitchen:    6x7  tiles (cols 16..21, rows 0..6)
## Back wall / window rows: rows 0..2
## Shared wall gap (doorway): between col 15 and col 16 on rows 4..5
const MAP_COLS: int = 22
const MAP_ROWS: int = 12
const MAIN_FLOOR_RECT: Rect2i = Rect2i(0, 3, 16, 9)
const KITCHEN_FLOOR_RECT: Rect2i = Rect2i(16, 3, 6, 4)

## Cells that solid furniture may NEVER cover (keeps doorway & front exit passable).
const PROTECTED_CELLS: Array[Vector2i] = [
	Vector2i(7, 11),  # Front door left
	Vector2i(8, 11),  # Front door right
	Vector2i(15, 4),  # Kitchen doorway main side (top)
	Vector2i(15, 5),  # Kitchen doorway main side (bottom)
	Vector2i(16, 4),  # Kitchen doorway kitchen side (top)
	Vector2i(16, 5),  # Kitchen doorway kitchen side (bottom)
]

## Modular floor-plan instance state (defaults match starter apartment constants).
var floor_rects: Array[Rect2i] = [MAIN_FLOOR_RECT, KITCHEN_FLOOR_RECT]
var protected_cells: Array[Vector2i] = PROTECTED_CELLS.duplicate()
var shared_wall_x: int = 15
var doorway_rows: Array[int] = [4, 5]
var map_cols: int = MAP_COLS
var map_rows: int = MAP_ROWS

## layer (int) -> Dictionary[Vector2i, String (instance_id)]
var occupancy: Dictionary = {
	FurnitureRes.PlacementLayer.FLOOR_SOLID: {},
	FurnitureRes.PlacementLayer.RUG: {},
	FurnitureRes.PlacementLayer.WALL_DECOR: {},
	FurnitureRes.PlacementLayer.TABLETOP: {},
}

## instance_id -> {res, origin, rot}
var placed: Dictionary = {}


static func _parse_rect2i(raw: Variant) -> Rect2i:
	if raw is Rect2i:
		return raw as Rect2i
	if raw is Array and (raw as Array).size() >= 4:
		var a: Array = raw as Array
		return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))
	return Rect2i()


static func _parse_vec2i(raw: Variant) -> Vector2i:
	if raw is Vector2i:
		return raw as Vector2i
	if raw is Array and (raw as Array).size() >= 2:
		var a: Array = raw as Array
		return Vector2i(int(a[0]), int(a[1]))
	return Vector2i.ZERO


func configure_floor_plan(plan: Dictionary) -> void:
	var new_rects: Array[Rect2i] = []
	if plan.has("floor_rects") and plan["floor_rects"] is Array:
		for rv: Variant in (plan["floor_rects"] as Array):
			var r: Rect2i = _parse_rect2i(rv)
			if r.size.x > 0 and r.size.y > 0:
				new_rects.append(r)
	else:
		if plan.has("main_rect"):
			var mr: Rect2i = _parse_rect2i(plan["main_rect"])
			if mr.size.x > 0 and mr.size.y > 0:
				new_rects.append(mr)
		if plan.has("kitchen_rect"):
			var kr: Rect2i = _parse_rect2i(plan["kitchen_rect"])
			if kr.size.x > 0 and kr.size.y > 0:
				new_rects.append(kr)
	if new_rects.is_empty():
		new_rects = [MAIN_FLOOR_RECT, KITCHEN_FLOOR_RECT]
	floor_rects = new_rects

	map_cols = maxi(1, int(plan.get("map_cols", MAP_COLS)))
	map_rows = maxi(1, int(plan.get("map_rows", MAP_ROWS)))
	shared_wall_x = int(plan.get("shared_wall_x", 15))

	var new_door_rows: Array[int] = []
	if plan.has("doorway_rows") and plan["doorway_rows"] is Array:
		for dr: Variant in (plan["doorway_rows"] as Array):
			new_door_rows.append(int(dr))
	else:
		new_door_rows = [4, 5]
	doorway_rows = new_door_rows

	var new_protected: Array[Vector2i] = []
	if plan.has("protected_cells") and plan["protected_cells"] is Array:
		for pv: Variant in (plan["protected_cells"] as Array):
			var pc: Vector2i = _parse_vec2i(pv)
			if not new_protected.has(pc):
				new_protected.append(pc)
	else:
		var main_r: Rect2i = floor_rects[0]
		var door_col: int = int(plan.get("door_col", 7))
		var exit_row: int = main_r.end.y - 1
		for c: Vector2i in [Vector2i(door_col, exit_row), Vector2i(door_col + 1, exit_row)]:
			if not new_protected.has(c):
				new_protected.append(c)
		if shared_wall_x >= 0:
			for dr: int in doorway_rows:
				for c: Vector2i in [Vector2i(shared_wall_x, dr), Vector2i(shared_wall_x + 1, dr)]:
					if not new_protected.has(c):
						new_protected.append(c)
	protected_cells = new_protected

	for layer_key: Variant in occupancy.keys():
		(occupancy[layer_key] as Dictionary).clear()
	placed.clear()


static func cell_to_world_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE_SIZE + TILE_SIZE * 0.5, cell.y * TILE_SIZE + TILE_SIZE * 0.5)


static func cell_to_world_rect(origin: Vector2i, fp: Vector2i) -> Rect2:
	return Rect2(Vector2(origin * TILE_SIZE), Vector2(fp * TILE_SIZE))


static func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(world_pos.x / float(TILE_SIZE))), int(floor(world_pos.y / float(TILE_SIZE))))


func is_floor_cell(cell: Vector2i) -> bool:
	for r: Rect2i in floor_rects:
		if r.has_point(cell):
			return true
	return false


func is_protected(cell: Vector2i) -> bool:
	return protected_cells.has(cell)


func can_step_between(a: Vector2i, b: Vector2i) -> bool:
	if not is_floor_cell(a) or not is_floor_cell(b):
		return false
	# Shared wall between shared_wall_x (main room) and shared_wall_x + 1 (kitchen):
	# ONLY open on doorway_rows! (-1 = open-plan, no shared wall)
	if shared_wall_x >= 0:
		if (a.x == shared_wall_x and b.x == shared_wall_x + 1) or (a.x == shared_wall_x + 1 and b.x == shared_wall_x):
			return doorway_rows.has(a.y) and doorway_rows.has(b.y)
	return true


func is_cell_walkable(cell: Vector2i) -> bool:
	if not is_floor_cell(cell):
		return false
	var solid_map: Dictionary = occupancy[FurnitureRes.PlacementLayer.FLOOR_SOLID]
	return not solid_map.has(cell)


func get_item_at(layer: int, cell: Vector2i) -> String:
	var layer_map: Dictionary = occupancy.get(layer, {})
	return String(layer_map.get(cell, ""))


func get_solid_or_rug_at(cell: Vector2i) -> String:
	var solid_id: String = get_item_at(FurnitureRes.PlacementLayer.FLOOR_SOLID, cell)
	if not solid_id.is_empty():
		return solid_id
	return get_item_at(FurnitureRes.PlacementLayer.RUG, cell)


func _floor_rect_index_of(cell: Vector2i) -> int:
	for i: int in range(floor_rects.size()):
		if floor_rects[i].has_point(cell):
			return i
	return -1


func can_place(
	res: Resource,
	origin: Vector2i,
	rot: int,
	ignore_id: String = "",
	player_cell: Vector2i = Vector2i(-99, -99),
	pet_cell: Vector2i = Vector2i(-99, -99),
) -> bool:
	if res == null:
		return false
	var fp: Vector2i = res.get_rotated_footprint(rot)
	var layer: int = int(res.get("placement_layer"))
	var blocks: bool = bool(res.get("blocks_walk"))
	var layer_map: Dictionary = occupancy.get(layer, {})

	var first_rect_idx: int = -1

	for dy: int in range(fp.y):
		for dx: int in range(fp.x):
			var cell: Vector2i = origin + Vector2i(dx, dy)
			var rect_idx: int = _floor_rect_index_of(cell)
			if rect_idx < 0:
				return false
			# Never let one item straddle across two different floor_rects when a shared wall exists
			if shared_wall_x >= 0:
				if first_rect_idx < 0:
					first_rect_idx = rect_idx
				elif rect_idx != first_rect_idx:
					return false
			var existing: String = String(layer_map.get(cell, ""))
			if not existing.is_empty() and existing != ignore_id:
				return false
			if blocks:
				if is_protected(cell):
					return false
				if cell == player_cell or cell == pet_cell:
					return false

	return true


func place_item(res: Resource, origin: Vector2i, rot: int = 0) -> bool:
	var iid: String = String(res.get("id"))
	if iid.is_empty():
		return false
	remove_item(iid)
	var fp: Vector2i = res.get_rotated_footprint(rot)
	var layer: int = int(res.get("placement_layer"))
	var layer_map: Dictionary = occupancy[layer]
	for dy: int in range(fp.y):
		for dx: int in range(fp.x):
			layer_map[origin + Vector2i(dx, dy)] = iid
	placed[iid] = {
		"res": res,
		"origin": origin,
		"rot": rot,
	}
	return true


func remove_item(item_id: String) -> void:
	if not placed.has(item_id):
		return
	var entry: Dictionary = placed[item_id]
	var res: Resource = entry["res"] as Resource
	var origin: Vector2i = entry["origin"]
	var rot: int = int(entry["rot"])
	var fp: Vector2i = res.get_rotated_footprint(rot)
	var layer: int = int(res.get("placement_layer"))
	var layer_map: Dictionary = occupancy[layer]
	for dy: int in range(fp.y):
		for dx: int in range(fp.x):
			var c: Vector2i = origin + Vector2i(dx, dy)
			if String(layer_map.get(c, "")) == item_id:
				layer_map.erase(c)
	placed.erase(item_id)


func serialize_layout() -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for iid_var: Variant in placed.keys():
		var iid: String = String(iid_var)
		var entry: Dictionary = placed[iid]
		var origin: Vector2i = entry["origin"]
		arr.append({
			"id": iid,
			"cell": [origin.x, origin.y],
			"rot": int(entry["rot"]),
		})
	return arr


func get_walkable_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Rect2i in floor_rects:
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if is_cell_walkable(c):
					out.append(c)
	return out


func get_random_reachable_cell(start: Vector2i, rng: RandomNumberGenerator) -> Vector2i:
	var reachable: Array[Vector2i] = _bfs_reachable(start)
	if reachable.is_empty():
		return start
	return reachable[rng.randi_range(0, reachable.size() - 1)]


func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if start == goal:
		return path
	var visited: Dictionary = {start: true}
	var parent: Dictionary = {}
	var queue: Array[Vector2i] = [start]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var found: bool = false
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == goal:
			found = true
			break
		for d: Vector2i in dirs:
			var nxt: Vector2i = cur + d
			if visited.has(nxt):
				continue
			if not can_step_between(cur, nxt):
				continue
			if not is_cell_walkable(nxt):
				continue
			visited[nxt] = true
			parent[nxt] = cur
			queue.append(nxt)
	if not found:
		return path
	var step: Vector2i = goal
	while step != start:
		path.push_front(step)
		step = parent[step]
	return path


func _bfs_reachable(start: Vector2i) -> Array[Vector2i]:
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var result: Array[Vector2i] = []
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur != start:
			result.append(cur)
		for d: Vector2i in dirs:
			var nxt: Vector2i = cur + d
			if visited.has(nxt):
				continue
			if not can_step_between(cur, nxt):
				continue
			if not is_cell_walkable(nxt):
				continue
			visited[nxt] = true
			queue.append(nxt)
	return result
