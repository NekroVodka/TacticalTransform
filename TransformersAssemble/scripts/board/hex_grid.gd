extends Node3D
class_name HexGrid

## Generates and manages the tactical hex grid (203 tiles).
## Layout: 15 columns (A-O), alternating 14/13 tiles, starting and ending with 14.
## Flat-top hexes, axial coordinates for logic.

signal tile_hovered(tile: HexTile)
signal tile_hover_exited(tile: HexTile)
signal tile_selected(tile: HexTile)
signal grid_generated(tile_count: int)

const COLUMNS: int = 15
const EVEN_COLUMN_ROWS: int = 14  # A,C,E,G,I,K,M,O (0-based even)
const ODD_COLUMN_ROWS: int = 13   # B,D,F,H,J,L,N

@export var hex_size: float = 1.2:
	set(value):
		hex_size = maxf(0.4, value)

@export var show_coordinates: bool = true:
	set(value):
		show_coordinates = value
		_update_labels_visibility()

@export var grid_line_color: Color = Color(0.35, 0.85, 1.0, 0.55)
@export var grid_fill_color: Color = Color(0.20, 0.75, 0.90, 0.10)

# Storage
var tiles: Dictionary = {}            # tile_id -> HexTile
var tiles_by_axial: Dictionary = {}   # "q,r" -> HexTile
var selected_tile: HexTile = null
var hovered_tile: HexTile = null
var _grid_offset: Vector3 = Vector3.ZERO

func _ready() -> void:
	generate_grid()

func clear_grid() -> void:
	for child in get_children():
		child.queue_free()
	tiles.clear()
	tiles_by_axial.clear()
	selected_tile = null
	hovered_tile = null

func generate_grid() -> void:
	clear_grid()
	# Wait one frame not necessary when called directly in editor/runtime simple case; 
	# but we build immediately.
	var total := 0
	for col in range(COLUMNS):
		var row_count := _rows_for_column(col)
		for row in range(row_count):
			var tile := _create_tile(col, row, row_count)
			add_child(tile)
			tiles[tile.tile_id] = tile
			tiles_by_axial[_axial_key(tile.axial_coordinates)] = tile
			total += 1

	_center_grid()
	grid_generated.emit(total)
	print("[HexGrid] Generated %d tiles." % total)

func _rows_for_column(col: int) -> int:
	return EVEN_COLUMN_ROWS if col % 2 == 0 else ODD_COLUMN_ROWS

func _create_tile(col: int, row: int, row_count: int) -> HexTile:
	var tile_id := _make_tile_id(col, row)
	var q := col
	var r := _compute_axial_r(col, row, row_count)
	var axial := Vector2i(q, r)
	var world_pos := axial_to_world(axial)

	var tile: HexTile = HexTile.new()
	tile.setup(tile_id, col, row, axial, hex_size)
	tile.position = world_pos
	tile.state_colors[HexTile.TileState.NORMAL] = grid_fill_color
	# Connect signals (kept for compatibility; battle scene also uses direct picking)
	tile.tile_hovered.connect(_on_tile_hovered)
	tile.tile_hover_exited.connect(_on_tile_hover_exited)
	tile.tile_selected.connect(_on_tile_selected)
	return tile

func _make_tile_id(col: int, row: int) -> String:
	var letter := String.chr(65 + col)  # A-O
	var number := row + 1
	return "%s%02d" % [letter, number]

func _compute_axial_r(col: int, row: int, _row_count: int) -> int:
	# Flat-top axial coordinates.
	# world_x = size * 1.5 * q
	# world_z = size * sqrt(3) * (r + q/2)
	# q = col. We center columns using the same base as the 14-tile columns so that
	# 13-tile columns are simply one tile shorter (no vertical drift), producing a
	# proper honeycomb with correct adjacency.
	var q := col
	var base_rows := EVEN_COLUMN_ROWS  # 14
	var r_offset := -int(floor(float(base_rows) / 2.0)) - int(floor(float(q) / 2.0))
	return row + r_offset

func axial_to_world(axial: Vector2i) -> Vector3:
	var q := axial.x
	var r := axial.y
	var x := hex_size * 1.5 * float(q)
	var z := hex_size * sqrt(3.0) * (float(r) + float(q) / 2.0)
	return Vector3(x, 0.0, z)

func world_to_axial(world_pos: Vector3) -> Vector2i:
	# Inverse of flat-top axial to world, then round.
	var q_float := (2.0 / 3.0 * world_pos.x) / hex_size
	var r_float := (-1.0 / 3.0 * world_pos.x + sqrt(3.0) / 3.0 * world_pos.z) / hex_size
	return _hex_round(q_float, r_float)

func _hex_round(q_float: float, r_float: float) -> Vector2i:
	# Cube rounding
	var x := q_float
	var z := r_float
	var y := -x - z
	var rx := roundf(x)
	var ry := roundf(y)
	var rz := roundf(z)

	var x_diff: float = absf(rx - x)
	var y_diff: float = absf(ry - y)
	var z_diff: float = absf(rz - z)

	if x_diff > y_diff and x_diff > z_diff:
		rx = -ry - rz
	elif y_diff > z_diff:
		ry = -rx - rz
	else:
		rz = -rx - ry

	return Vector2i(int(rx), int(rz))

func _center_grid() -> void:
	# Center all tiles around local origin.
	if tiles.is_empty():
		return
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for tile: HexTile in tiles.values():
		min_x = minf(min_x, tile.position.x)
		max_x = maxf(max_x, tile.position.x)
		min_z = minf(min_z, tile.position.z)
		max_z = maxf(max_z, tile.position.z)
	var center := Vector3((min_x + max_x) / 2.0, 0.0, (min_z + max_z) / 2.0)
	_grid_offset = center
	for tile: HexTile in tiles.values():
		tile.position -= center

func _axial_key(axial: Vector2i) -> String:
	return "%d,%d" % [axial.x, axial.y]

# --- Queries ---

func get_tile(tile_id: String) -> HexTile:
	return tiles.get(tile_id.to_upper(), null)

func get_tile_by_axial(axial: Vector2i) -> HexTile:
	return tiles_by_axial.get(_axial_key(axial), null)

func get_tile_at_world(world_pos: Vector3) -> HexTile:
	var axial := world_to_axial(world_pos)
	return get_tile_by_axial(axial)

func get_tile_at_world_local(local_pos: Vector3) -> HexTile:
	# local_pos is in HexGrid local space (after centering). Convert back to axial space.
	var axial := world_to_axial(local_pos + _grid_offset)
	return get_tile_by_axial(axial)

func get_tile_id_from_axial(axial: Vector2i) -> String:
	var tile := get_tile_by_axial(axial)
	return tile.tile_id if tile else ""

func get_all_tiles() -> Array[HexTile]:
	var result: Array[HexTile] = []
	for t: HexTile in tiles.values():
		result.append(t)
	return result

# --- Neighbors / distance (flat-top axial) ---

const AXIAL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)
]

func get_neighbors(tile: HexTile) -> Array[HexTile]:
	var result: Array[HexTile] = []
	for dir in AXIAL_DIRECTIONS:
		var n := get_tile_by_axial(tile.axial_coordinates + dir)
		if n:
			result.append(n)
	return result

func get_neighbor_ids(tile_id: String) -> Array[String]:
	var tile := get_tile(tile_id)
	if tile == null:
		return []
	var ids: Array[String] = []
	for n in get_neighbors(tile):
		ids.append(n.tile_id)
	return ids

func hex_distance(a: HexTile, b: HexTile) -> int:
	return hex_distance_axial(a.axial_coordinates, b.axial_coordinates)

func hex_distance_axial(a: Vector2i, b: Vector2i) -> int:
	var dq: int = abs(a.x - b.x)
	var dr: int = abs(a.y - b.y)
	var ds: int = abs((-a.x - a.y) - (-b.x - b.y))
	return maxi(dq, maxi(dr, ds))

func get_tiles_in_range(origin: HexTile, radius: int) -> Array[HexTile]:
	var result: Array[HexTile] = []
	for tile: HexTile in tiles.values():
		if hex_distance(origin, tile) <= radius:
			result.append(tile)
	return result

# --- Selection / highlight ---

func select_tile(tile: HexTile) -> void:
	if selected_tile and is_instance_valid(selected_tile):
		selected_tile.set_selected(false)
	selected_tile = tile
	if selected_tile:
		selected_tile.set_selected(true)

func deselect() -> void:
	if selected_tile and is_instance_valid(selected_tile):
		selected_tile.set_selected(false)
	selected_tile = null

func clear_highlights() -> void:
	for tile: HexTile in tiles.values():
		tile.clear_highlight()
	if selected_tile and is_instance_valid(selected_tile):
		selected_tile.set_selected(true)

func highlight_tiles(tile_list: Array[HexTile], state: HexTile.TileState) -> void:
	for tile in tile_list:
		if tile == selected_tile:
			continue
		tile.set_base_state(state)
		if tile.current_state != HexTile.TileState.HOVER and tile.current_state != HexTile.TileState.SELECTED:
			tile.set_tile_state(state)

# --- Movement range (BFS considering costs/occupancy) ---

func get_reachable_tiles(start: HexTile, max_cost: int, ignore_occupancy: bool = false, allow_pass_through_allies: bool = true) -> Array[HexTile]:
	var result: Array[HexTile] = []
	if start == null:
		return result

	var visited: Dictionary = {} # axial_key -> best_cost
	var frontier: Array[Dictionary] = []
	frontier.append({"tile": start, "cost": 0})
	visited[_axial_key(start.axial_coordinates)] = 0

	while not frontier.is_empty():
		# Simple pop of lowest cost (small grid, no need for heap)
		var best_idx := 0
		for i in range(1, frontier.size()):
			if int(frontier[i]["cost"]) < int(frontier[best_idx]["cost"]):
				best_idx = i
		var current: Dictionary = frontier.pop_at(best_idx)
		var current_tile: HexTile = current["tile"]
		var current_cost: int = current["cost"]

		for neighbor in get_neighbors(current_tile):
			var step_cost := _movement_step_cost(current_tile, neighbor)
			var new_cost := current_cost + step_cost
			if new_cost > max_cost:
				continue
			if not _can_enter_tile(neighbor, ignore_occupancy, allow_pass_through_allies):
				continue
			var key := _axial_key(neighbor.axial_coordinates)
			if not visited.has(key) or new_cost < int(visited[key]):
				visited[key] = new_cost
				frontier.append({"tile": neighbor, "cost": new_cost})

	for key in visited.keys():
		if int(visited[key]) <= 0:
			continue
		var tile: HexTile = tiles_by_axial.get(key, null)
		if tile and not tile.is_occupied:
			result.append(tile)
	return result

func _movement_step_cost(from_tile: HexTile, to_tile: HexTile) -> int:
	var cost := maxi(1, to_tile.movement_cost)
	# Elevation cost: +1 per level going up
	if to_tile.elevation > from_tile.elevation:
		cost += (to_tile.elevation - from_tile.elevation)
	# Water/debris entry penalties can be modeled here or in rules layer; keep basic for now.
	return cost

func _can_enter_tile(tile: HexTile, ignore_occupancy: bool, _allow_pass_through_allies: bool) -> bool:
	if not tile.is_passable:
		return false
	if tile.is_occupied and not ignore_occupancy:
		return false
	return true

# --- Signals ---

func _on_tile_hovered(tile: HexTile) -> void:
	hovered_tile = tile
	tile_hovered.emit(tile)

func _on_tile_hover_exited(tile: HexTile) -> void:
	if hovered_tile == tile:
		hovered_tile = null
	tile_hover_exited.emit(tile)

func _on_tile_selected(tile: HexTile) -> void:
	select_tile(tile)
	tile_selected.emit(tile)

func _update_labels_visibility() -> void:
	for tile: HexTile in tiles.values():
		var label := tile.get_node_or_null("IDLabel") as Label3D
		if label:
			label.visible = show_coordinates

# --- Debug/validation ---

func validate_grid() -> Dictionary:
	var expected := 203
	var ok_count := tiles.size() == expected
	# Check a few known tiles exist
	var required := ["A01", "A14", "B01", "B13", "O01", "O14", "H07"]
	var missing: Array[String] = []
	for id in required:
		if not tiles.has(id):
			missing.append(id)
	# Adjacency sanity check for a middle tile
	var center := get_tile("H07")
	var neighbor_count := 0
	if center:
		neighbor_count = get_neighbors(center).size()
	return {
		"ok": ok_count and missing.is_empty(),
		"tile_count": tiles.size(),
		"expected": expected,
		"missing_required": missing,
		"center_h07_neighbors": neighbor_count,
	}
