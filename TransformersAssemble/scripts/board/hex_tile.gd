extends Area3D
class_name HexTile

## A single hex tile on the tactical board.
## Holds gameplay data and visual state. Generated at runtime by HexGrid.

signal tile_hovered(tile: HexTile)
signal tile_hover_exited(tile: HexTile)
signal tile_selected(tile: HexTile)

# --- Identity / coordinates ---
var tile_id: String = ""
var column_index: int = 0  # 0-based (A = 0)
var row_index: int = 0     # 0-based position within column
var axial_coordinates: Vector2i = Vector2i.ZERO  # (q, r)

# --- Gameplay data ---
var elevation: int = 0
var terrain_type: TerrainTypes.TerrainType = TerrainTypes.TerrainType.NORMAL
var movement_cost: int = 1
var is_occupied: bool = false
var occupying_unit: Node = null
var is_passable: bool = true
var is_target: bool = false
# Objetivo de escenario (Sleeping Leviathan): duenio 0=neutral, 1, 2; VP por fase.
var objective_owner: int = 0
var objective_vp: int = 0

# --- Visual/state ---
enum TileState { NORMAL, HOVER, SELECTED, MOVEMENT, DASH, ATTACK, RESCUE, BLOCKED, OCCUPIED, OBJECTIVE }

var current_state: TileState = TileState.NORMAL
var base_state: TileState = TileState.NORMAL  # state to return to when not hovered/selected

## Altura visual por nivel de elevacion (placeholder; ajustar al arte final).
const ELEVATION_STEP_HEIGHT := 0.25

var hex_size: float = 1.0
var _mesh_instance: MeshInstance3D
var _outline_mesh: MeshInstance3D
var _collision: CollisionShape3D
var _label: Label3D
# Marcador visual del objetivo (poste de color por duenio).
var _objective_marker: MeshInstance3D
# Objeto 3D SEPARADO que representa el terreno elevado (placeholder: prisma
# hexagonal de color). La malla del hex se queda plana en el suelo; esto mas
# adelante sera la malla real del terreno (colina, rocas, etc.).
var _elevation_block: MeshInstance3D

# State colors (can be overridden by grid)
var state_colors: Dictionary = {
	TileState.NORMAL: Color(0.20, 0.75, 0.90, 0.10),
	TileState.HOVER: Color(0.30, 0.70, 1.00, 0.45),
	TileState.SELECTED: Color(1.00, 0.85, 0.20, 0.45),
	TileState.MOVEMENT: Color(0.20, 0.90, 0.45, 0.35),
	TileState.DASH: Color(0.95, 0.60, 0.15, 0.45),
	TileState.ATTACK: Color(0.95, 0.25, 0.25, 0.35),
	TileState.RESCUE: Color(0.30, 0.80, 0.95, 0.45),
	TileState.BLOCKED: Color(0.40, 0.10, 0.10, 0.30),
	TileState.OCCUPIED: Color(0.25, 0.45, 0.95, 0.30),
	TileState.OBJECTIVE: Color(0.95, 0.70, 0.10, 0.35),
}

func setup(p_tile_id: String, p_col: int, p_row: int, p_axial: Vector2i, p_hex_size: float) -> void:
	tile_id = p_tile_id
	column_index = p_col
	row_index = p_row
	axial_coordinates = p_axial
	hex_size = p_hex_size
	name = "Tile_%s" % tile_id
	_build_visuals()
	_refresh_visual()

func _build_visuals() -> void:
	# Flat hex mesh (thin cylinder-like prism approximated with a flat mesh)
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "HexMesh"
	_mesh_instance.mesh = _create_flat_hex_mesh(hex_size * 0.96, 0.04)
	_mesh_instance.material_override = _make_material(state_colors[TileState.NORMAL])
	add_child(_mesh_instance)

	# Outline (slightly larger, wireframe-like rim using a second thin mesh)
	_outline_mesh = MeshInstance3D.new()
	_outline_mesh.name = "HexOutline"
	_outline_mesh.mesh = _create_hex_outline_mesh(hex_size * 0.98, 0.05)
	_outline_mesh.material_override = _make_outline_material(Color(0.35, 0.85, 1.0, 0.55))
	add_child(_outline_mesh)

	# Collision kept only as optional shape container; manual picking uses plane+axial.
	# Disabled so tile Areas do not block unit raycasts.
	_collision = CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = hex_size * 0.82
	shape.height = 0.12
	_collision.shape = shape
	_collision.position = Vector3(0, 0.02, 0)
	_collision.disabled = true
	add_child(_collision)

	# ID label (small, shown on top of tile)
	_label = Label3D.new()
	_label.name = "IDLabel"
	_label.text = tile_id
	_label.font_size = 18
	_label.pixel_size = 0.005
	_label.position = Vector3(0, 0.06, 0)
	_label.rotation_degrees = Vector3(-90, 0, 0)
	_label.modulate = Color(0.8, 0.9, 1.0, 0.55)
	_label.no_depth_test = false
	add_child(_label)

	# Objeto de elevacion (placeholder hexagonal). elevation 0 = invisible.
	_elevation_block = MeshInstance3D.new()
	_elevation_block.name = "ElevationBlock"
	add_child(_elevation_block)
	_refresh_elevation_visual()

	# Input picking is handled by BattleScene raycast for consistent behavior.
	# Keep ray_pickable disabled so Area3D object picking does not consume mouse events.
	input_ray_pickable = false
	monitoring = false
	monitorable = false

func _create_flat_hex_mesh(radius: float, height: float) -> ArrayMesh:
	# Flat-top hex: vertices at angles 0,60,120,180,240,300 degrees
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_y := height / 2.0
	var bottom_y := -height / 2.0
	var center_top := Vector3(0, top_y, 0)
	var center_bottom := Vector3(0, bottom_y, 0)

	# Top face
	for i in range(6):
		var a1 := deg_to_rad(60.0 * i)
		var a2 := deg_to_rad(60.0 * (i + 1))
		var p1 := Vector3(cos(a1) * radius, top_y, sin(a1) * radius)
		var p2 := Vector3(cos(a2) * radius, top_y, sin(a2) * radius)
		_add_tri(st, center_top, p1, p2, Vector3.UP)

	# Bottom face
	for i in range(6):
		var a1 := deg_to_rad(60.0 * i)
		var a2 := deg_to_rad(60.0 * (i + 1))
		var p1 := Vector3(cos(a1) * radius, bottom_y, sin(a1) * radius)
		var p2 := Vector3(cos(a2) * radius, bottom_y, sin(a2) * radius)
		_add_tri(st, center_bottom, p2, p1, Vector3.DOWN)

	# Sides
	for i in range(6):
		var a1 := deg_to_rad(60.0 * i)
		var a2 := deg_to_rad(60.0 * (i + 1))
		var t1 := Vector3(cos(a1) * radius, top_y, sin(a1) * radius)
		var t2 := Vector3(cos(a2) * radius, top_y, sin(a2) * radius)
		var b1 := Vector3(cos(a1) * radius, bottom_y, sin(a1) * radius)
		var b2 := Vector3(cos(a2) * radius, bottom_y, sin(a2) * radius)
		var normal := (Vector3(cos((a1 + a2) / 2.0), 0, sin((a1 + a2) / 2.0))).normalized()
		_add_tri(st, t1, b1, b2, normal)
		_add_tri(st, t1, b2, t2, normal)

	st.index()
	return st.commit()

func _create_hex_outline_mesh(radius: float, height: float) -> ArrayMesh:
	# Thin rim: 6 quads forming the top border
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_y := height / 2.0 + 0.001
	var inner := radius * 0.93
	var outer := radius
	for i in range(6):
		var a1 := deg_to_rad(60.0 * i)
		var a2 := deg_to_rad(60.0 * (i + 1))
		var o1 := Vector3(cos(a1) * outer, top_y, sin(a1) * outer)
		var o2 := Vector3(cos(a2) * outer, top_y, sin(a2) * outer)
		var i1 := Vector3(cos(a1) * inner, top_y, sin(a1) * inner)
		var i2 := Vector3(cos(a2) * inner, top_y, sin(a2) * inner)
		_add_tri(st, i1, o1, o2, Vector3.UP)
		_add_tri(st, i1, o2, i2, Vector3.UP)
	st.index()
	return st.commit()

func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)

func _make_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false
	return mat

func _make_outline_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false
	return mat

func _refresh_visual() -> void:
	if _mesh_instance == null:
		return
	var color: Color = state_colors.get(current_state, state_colors[TileState.NORMAL])
	# Blend terrain tint slightly when in normal state
	if current_state == TileState.NORMAL:
		var terrain_color: Color = TerrainTypes.get_color(terrain_type)
		color = color.lerp(terrain_color, 0.35)
	var mat := _mesh_instance.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = color

	# Outline color based on state
	var outline_color := Color(0.35, 0.85, 1.0, 0.45)
	match current_state:
		TileState.HOVER:
			outline_color = Color(0.5, 0.8, 1.0, 0.95)
		TileState.SELECTED:
			outline_color = Color(1.0, 0.85, 0.2, 0.95)
		TileState.MOVEMENT:
			outline_color = Color(0.3, 1.0, 0.5, 0.9)
		TileState.DASH:
			outline_color = Color(1.0, 0.65, 0.2, 0.95)
		TileState.ATTACK:
			outline_color = Color(1.0, 0.3, 0.3, 0.9)
		TileState.OBJECTIVE:
			outline_color = Color(1.0, 0.75, 0.2, 0.9)
		TileState.OCCUPIED:
			outline_color = Color(0.4, 0.65, 1.0, 0.9)
	var outline_mat := _outline_mesh.material_override as StandardMaterial3D
	if outline_mat:
		outline_mat.albedo_color = outline_color

func set_tile_state(new_state: TileState) -> void:
	current_state = new_state
	_refresh_visual()

func set_base_state(new_state: TileState) -> void:
	base_state = new_state
	if current_state != TileState.HOVER and current_state != TileState.SELECTED:
		current_state = base_state
		_refresh_visual()

func set_selected(selected: bool) -> void:
	if selected:
		set_tile_state(TileState.SELECTED)
	else:
		set_tile_state(base_state)

func clear_highlight() -> void:
	base_state = TileState.NORMAL
	current_state = TileState.NORMAL
	_refresh_visual()

func set_terrain(new_terrain: TerrainTypes.TerrainType) -> void:
	terrain_type = new_terrain
	var data := TerrainTypes.get_data(new_terrain)
	movement_cost = int(data.get("movement_cost", 1))
	is_passable = not bool(data.get("blocks_movement", false))
	var elev_offset := int(data.get("elevation_offset", 0))
	elevation = max(elevation, elev_offset)
	set_elevation_level(elevation)  # refresca el objeto visual de elevacion
	_refresh_visual()

func set_occupant(unit: Node) -> void:
	occupying_unit = unit
	is_occupied = unit != null
	if is_occupied and base_state == TileState.NORMAL:
		base_state = TileState.OCCUPIED
	elif not is_occupied and base_state == TileState.OCCUPIED:
		base_state = TileState.NORMAL
	if current_state != TileState.HOVER and current_state != TileState.SELECTED:
		current_state = base_state
	_refresh_visual()

## Convierte este tile en objetivo de escenario (duenio neutral + marcador).
func setup_objective(vp: int) -> void:
	is_target = true
	objective_vp = vp
	objective_owner = 0
	set_base_state(TileState.OBJECTIVE)
	set_tile_state(TileState.OBJECTIVE)
	if _objective_marker == null:
		_objective_marker = MeshInstance3D.new()
		_objective_marker.name = "ObjectiveMarker"
		var marker_mesh := CylinderMesh.new()
		marker_mesh.top_radius = 0.16
		marker_mesh.bottom_radius = 0.16
		marker_mesh.height = 0.55
		marker_mesh.radial_segments = 6
		_objective_marker.mesh = marker_mesh
		add_child(_objective_marker)
	_refresh_objective_marker()

## Cambia el duenio del objetivo (0 neutral, 1, 2) y refresca el marcador.
## (El parámetro no se llama "owner": sombrearía la propiedad de Node.)
func set_objective_owner(new_owner: int) -> void:
	objective_owner = new_owner
	_refresh_objective_marker()

## Poste de color sobre la plataforma: gris neutral, rojo J1, morado J2.
func _refresh_objective_marker() -> void:
	if _objective_marker == null:
		return
	if not is_target:
		_objective_marker.visible = false
		return
	_objective_marker.visible = true
	var height := ELEVATION_STEP_HEIGHT * elevation
	_objective_marker.position = Vector3(0, height + 0.4, 0)
	var mat := StandardMaterial3D.new()
	if objective_owner == 0:
		mat.albedo_color = Color(0.72, 0.72, 0.72)
	elif objective_owner == 1:
		mat.albedo_color = Color(0.95, 0.35, 0.35)
	else:
		mat.albedo_color = Color(0.80, 0.40, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_objective_marker.material_override = mat

## Nombre legible del duenio del objetivo.
func get_objective_owner_name() -> String:
	if objective_owner == 1:
		return "Jugador 1"
	if objective_owner == 2:
		return "Jugador 2"
	return "Neutral"

func set_elevation_level(level: int) -> void:
	elevation = maxi(0, level)
	# La elevacion es solo dato + objeto visual; la malla del hex no se mueve.
	_refresh_elevation_visual()

## Refresca el objeto visual de elevacion: prisma hexagonal de color sobre la
## malla plana del hex. elevation 0 = invisible. Mas adelante este objeto se
## sustituye por la malla real del terreno (colina, rocas, edificios...).
func _refresh_elevation_visual() -> void:
	if _elevation_block == null:
		return
	if elevation <= 0:
		_elevation_block.visible = false
		if _label != null:
			_label.position.y = 0.06
		return
	_elevation_block.visible = true
	var height := ELEVATION_STEP_HEIGHT * elevation
	# Misma geometria Y orientacion que la malla del hex (_create_flat_hex_mesh),
	# asi el prisma de elevacion queda perfectamente alineado con el grid.
	var prism := _create_flat_hex_mesh(hex_size * 0.92, height)
	_elevation_block.mesh = prism
	_elevation_block.position = Vector3(0, height / 2.0, 0)
	var mat := StandardMaterial3D.new()
	# Color placeholder por nivel (1 = marron claro, 2+ = marron oscuro)
	mat.albedo_color = Color(0.55, 0.45, 0.30) if elevation == 1 else Color(0.40, 0.34, 0.26)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_elevation_block.material_override = mat
	# La etiqueta de ID flota sobre la plataforma
	if _label != null:
		_label.position.y = height + 0.06

## Punto en la SUPERFICIE de un tile (suelo + altura de su plataforma de
## elevacion). Usar para colocar unidades, marcadores, efectos, etc.
static func surface_position(tile: HexTile) -> Vector3:
	if tile == null:
		return Vector3.ZERO
	return tile.global_position + Vector3(0, ELEVATION_STEP_HEIGHT * tile.elevation, 0)

func _on_mouse_entered() -> void:
	if current_state != TileState.SELECTED:
		set_tile_state(TileState.HOVER)
	tile_hovered.emit(self)

func _on_mouse_exited() -> void:
	if current_state == TileState.HOVER:
		set_tile_state(base_state)
	tile_hover_exited.emit(self)

func _on_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			tile_selected.emit(self)

func get_summary() -> String:
	var lines: Array[String] = []
	lines.append("Tile: %s" % tile_id)
	lines.append("Column: %s (%d)  Row: %d" % [String.chr(65 + column_index), column_index, row_index + 1])
	lines.append("Axial: (q=%d, r=%d)" % [axial_coordinates.x, axial_coordinates.y])
	lines.append("Terrain: %s" % TerrainTypes.get_terrain_name(terrain_type))
	lines.append("Elevation: %d" % elevation)
	lines.append("Passable: %s" % ("Yes" if is_passable else "No"))
	lines.append("Occupied: %s" % ("Yes" if is_occupied else "No"))
	return "\n".join(lines)
