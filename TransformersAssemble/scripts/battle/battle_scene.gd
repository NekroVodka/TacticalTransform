extends Node3D

## Orquestador ligero de la escena de batalla.
## Conecta: BattleInput, MovementSystem, BattleUI, TurnManager, GameState.
## No contiene lógica compleja; solo coordina.

@onready var board_manager: BoardManager = %BoardManager
@onready var hex_grid: HexGrid = %HexGrid
@onready var tactical_camera: TacticalCamera = %TacticalCamera
@onready var selection_marker: MeshInstance3D = %SelectionMarker

# UI nodes
@onready var tile_info_label: RichTextLabel = %TileInfoLabel
@onready var unit_info_label: RichTextLabel = %UnitInfoLabel
@onready var controls_label: Label = %ControlsLabel
@onready var status_label: Label = %StatusLabel
@onready var mode_label: Label = %ModeLabel
@onready var back_button: Button = %BackButton
@onready var reset_camera_button: Button = %ResetCameraButton
@onready var toggle_coords_button: Button = %ToggleCoordsButton

# Subsistemas
var battle_input: BattleInput
var movement_system: MovementSystem
var battle_ui: BattleUI

# Estado local
var units: Array[Unit] = []
var active_unit: Unit = null
var current_player_id: int = 1
var base_tile_p1: HexTile = null
var base_tile_p2: HexTile = null

func _ready() -> void:
	_connect_scene_signals()
	_init_subsystems()
	_initialize_board_state()
	_update_turn_ui()

func _connect_scene_signals() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reset_camera_button.pressed.connect(_on_reset_camera_pressed)
	toggle_coords_button.pressed.connect(_on_toggle_coords_pressed)
	# GameState signals
	GameState.unit_activated.connect(_on_game_state_unit_activated)
	GameState.activation_ended.connect(_on_game_state_activation_ended)
	GameState.timeline_space_changed.connect(_on_timeline_space_changed)
	GameState.phase_changed.connect(_on_phase_changed)

func _init_subsystems() -> void:
	battle_input = BattleInput.new()
	add_child(battle_input)
	battle_input.set_hex_grid(hex_grid)

	movement_system = MovementSystem.new()
	add_child(movement_system)

	battle_ui = BattleUI.new()
	add_child(battle_ui)
	battle_ui.set_controls(controls_label, tile_info_label, unit_info_label, status_label, mode_label)
	battle_ui.set_controls_help("LMB: Seleccionar / mover unidad activa  |  RMB drag: Orbitar  |  MMB drag: Pan  |  WASD: Pan  |  Q/E: Rotar  |  Wheel/R/F: Zoom")

	# Conectar señales de subsistemas
	battle_input.unit_clicked.connect(_on_input_unit_clicked)
	battle_input.tile_clicked.connect(_on_input_tile_clicked)
	battle_input.tile_hovered.connect(_on_input_tile_hovered)

	movement_system.move_started.connect(_on_move_started)
	movement_system.move_finished.connect(_on_move_finished)

func _initialize_board_state() -> void:
	var report: Dictionary = hex_grid.validate_grid()
	print("[BattleScene] Grid validation: ", report)
	status_label.text = "Grid: %d/%d tiles" % [int(report.get("tile_count", 0)), int(report.get("expected", 203))]

	# Limpiar estado de GameState al iniciar nueva batalla
	GameState._cleanup_invalid_units()
	GameState.units = []
	GameState.phase = 1
	GameState.current_timeline_space = 1
	GameState.current_player_id = 1
	GameState.last_player_to_act = 0
	GameState.vp_player_1 = 0
	GameState.vp_player_2 = 0
	GameState.game_log = []
	GameState._game_ended = false

	# Limpiar unidades locales
	units = []
	active_unit = null

	# Terreno de demostración
	_apply_demo_terrain()

	# Bases de despliegue
	base_tile_p1 = hex_grid.get_tile("A01")
	base_tile_p2 = hex_grid.get_tile("O14")

	# Crear unidades en reserva
	var data_p1 := UnitData.new()
	data_p1.unit_id = "P1_SCOUT_01"
	data_p1.display_name = "Autobot Scout"
	data_p1.faction = 0
	data_p1.hp_max = 10
	data_p1.vp_value = 5
	data_p1.timeline_start = 1

	var data_p2 := UnitData.new()
	data_p2.unit_id = "P2_SCOUT_01"
	data_p2.display_name = "Decepticon Scout"
	data_p2.faction = 1
	data_p2.hp_max = 10
	data_p2.vp_value = 5
	data_p2.timeline_start = 1

	_spawn_unit(data_p1, 1, null)
	_spawn_unit(data_p2, 2, null)

	_update_turn_ui()
	_update_unit_info()

func _spawn_unit(p_data: UnitData, p_owner: int, p_start_tile: HexTile) -> void:
	var unit_scene: PackedScene = load("res://scenes/units/unit.tscn")
	var unit_instance: Unit = unit_scene.instantiate() as Unit
	add_child(unit_instance)

	if p_start_tile == null:
		unit_instance.setup(p_data, p_owner, null)
		unit_instance.is_deployed = false
	else:
		unit_instance.setup(p_data, p_owner, p_start_tile)
		unit_instance.is_deployed = true

	units.append(unit_instance)
	GameState.register_unit(unit_instance)

	unit_instance.unit_selected.connect(_on_unit_selected_signal)
	unit_instance.unit_moved.connect(_on_unit_moved)
	unit_instance.unit_defeated.connect(_on_unit_defeated)
	unit_instance.unit_damaged.connect(_on_unit_damaged)

# --- Input handlers ---

func _on_input_unit_clicked(unit: Unit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	_select_unit(unit)

func _on_input_tile_clicked(tile: HexTile) -> void:
	if movement_system.is_moving:
		return
	battle_ui.show_tile_info(tile, false, hex_grid)
	selection_marker.visible = true
	selection_marker.global_position = tile.global_position + Vector3(0, 0.06, 0)

	var unit_on_tile := tile.occupying_unit
	if unit_on_tile is Unit:
		_select_unit(unit_on_tile as Unit)
		return

	if active_unit != null and active_unit.is_deployed and tile.base_state == HexTile.TileState.MOVEMENT:
		var path := movement_system.build_simple_path(active_unit.current_tile, tile, 3, hex_grid)
		if path.is_empty():
			status_label.text = "No hay camino válido a %s." % tile.tile_id
			return
		movement_system.start_move(active_unit, path)
		return

	hex_grid.clear_highlights()
	if active_unit != null:
		hex_grid.select_tile(active_unit.current_tile)
		movement_system.get_reachable_tiles(active_unit.current_tile, 3, hex_grid)
		_show_movement_range()
	mode_label.text = "Mode: Inspección. Unidad activa: %s." % (active_unit.unit_data.display_name if active_unit else "Ninguna")
	status_label.text = "Selected tile: %s" % tile.tile_id

func _on_input_tile_hovered(tile: HexTile) -> void:
	if movement_system.is_moving:
		return
	battle_ui.show_tile_info(tile, true, hex_grid)

# --- Selección de unidad ---

func _select_unit(p_unit: Unit) -> void:
	if p_unit == null or not is_instance_valid(p_unit):
		return

	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null and is_instance_valid(next_unit) and p_unit != next_unit:
		status_label.text = "No es el turno de %s. Le toca a %s (Jugador %d)." % [
			p_unit.unit_data.display_name if p_unit.unit_data else "?",
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id
		]
		battle_ui.show_unit_info(p_unit)
		return

	if active_unit == p_unit and p_unit.is_deployed and is_instance_valid(active_unit):
		# Re-seleccionar: mostrar rango otra vez
		selection_marker.visible = true
		selection_marker.global_position = active_unit.current_tile.global_position + Vector3(0, 0.06, 0)
		_show_movement_range()
		mode_label.text = "Mode: Unidad activa: %s (Jugador %d). Mueve a un hex verde." % [active_unit.unit_data.display_name, active_unit.owner_player_id]
		status_label.text = "Re-seleccionada: %s en %s" % [active_unit.unit_data.display_name, active_unit.current_tile.tile_id]
		battle_ui.show_unit_info(active_unit)
		return

	GameState.start_activation(p_unit)

# --- Señales de GameState ---

func _on_game_state_unit_activated(p_unit: Unit) -> void:
	if p_unit == null or not is_instance_valid(p_unit):
		return
	active_unit = p_unit
	current_player_id = p_unit.owner_player_id
	_update_turn_ui()

	if not p_unit.is_deployed:
		_deploy_unit_from_base(p_unit)
		return

	if p_unit.current_tile:
		tactical_camera.focus_on(p_unit.current_tile.global_position, false)
		hex_grid.select_tile(p_unit.current_tile)
		selection_marker.visible = true
		selection_marker.global_position = p_unit.current_tile.global_position + Vector3(0, 0.06, 0)
		_show_movement_range()
		battle_ui.show_unit_info(p_unit)

func _on_game_state_activation_ended(p_unit: Unit) -> void:
	if p_unit != null and is_instance_valid(p_unit) and active_unit == p_unit:
		_deselect_unit()
	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null and is_instance_valid(next_unit):
		_select_unit(next_unit)
	else:
		_update_turn_ui()

func _on_timeline_space_changed(space: int, phase: int) -> void:
	status_label.text = "Timeline: Phase %d, espacio %d" % [phase, space]
	_update_turn_ui()

func _on_phase_changed(phase: int) -> void:
	status_label.text = "Phase %d iniciada" % phase

# --- Movimiento ---

func _on_move_started(unit: Unit, path: Array[HexTile]) -> void:
	mode_label.text = "Mode: Moviendo..."
	status_label.text = "Moviendo %s a %s" % [unit.unit_data.display_name, path[path.size() - 1].tile_id]

func _on_move_finished(unit: Unit, tile: HexTile) -> void:
	if unit != null:
		mode_label.text = "Move completo. %s en %s." % [unit.unit_data.display_name, tile.tile_id]
		status_label.text = "Move completo. %s en %s." % [unit.unit_data.display_name, tile.tile_id]
		battle_ui.show_unit_info(unit)
		hex_grid.select_tile(unit.current_tile)
		GameState.end_activation(unit)

# --- Despliegue desde base ---

func _deploy_unit_from_base(p_unit: Unit) -> void:
	var base := base_tile_p1 if p_unit.owner_player_id == 1 else base_tile_p2
	if base == null:
		status_label.text = "No se encontró base para despliegue del Jugador %d." % p_unit.owner_player_id
		return
	p_unit.place_on_tile(base)
	p_unit.is_deployed = true
	hex_grid.select_tile(base)
	selection_marker.visible = true
	selection_marker.global_position = base.global_position + Vector3(0, 0.06, 0)
	_show_movement_range()
	mode_label.text = "%s desplegado en %s. Mueve a un hex verde." % [p_unit.unit_data.display_name, base.tile_id]
	status_label.text = "Desplegado: %s en %s" % [p_unit.unit_data.display_name, base.tile_id]
	battle_ui.show_unit_info(p_unit)

# --- Señales de unidad ---

func _on_unit_selected_signal(p_unit: Unit) -> void:
	_select_unit(p_unit)

func _on_unit_moved(p_unit: Unit, p_from: HexTile, p_to: HexTile) -> void:
	status_label.text = "%s se movió de %s a %s" % [p_unit.unit_data.display_name, p_from.tile_id, p_to.tile_id]
	battle_ui.show_unit_info(p_unit)

func _on_unit_defeated(p_unit: Unit) -> void:
	status_label.text = "%s ha sido derrotada y vuelve a reserva." % [p_unit.unit_data.display_name]
	if p_unit == active_unit:
		_deselect_unit()
	units.erase(p_unit)
	GameState.unregister_unit(p_unit)

func _on_unit_damaged(p_unit: Unit, p_damage: int, p_hp_remaining: int) -> void:
	status_label.text = "%s recibió %d daño. HP: %d/%d" % [p_unit.unit_data.display_name, p_damage, p_hp_remaining, p_unit.unit_data.hp_max]
	battle_ui.show_unit_info(p_unit)

# --- Utilidades ---

func _show_movement_range() -> void:
	if active_unit == null or not active_unit.is_deployed:
		return
	hex_grid.clear_highlights()
	var reachable := movement_system.get_reachable_tiles(active_unit.current_tile, 3, hex_grid)
	var filtered: Array[HexTile] = []
	for t in reachable:
		if t.is_passable and not t.is_occupied:
			filtered.append(t)
	hex_grid.highlight_tiles(filtered, HexTile.TileState.MOVEMENT)
	hex_grid.select_tile(active_unit.current_tile)

func _deselect_unit() -> void:
	active_unit = null
	hex_grid.deselect()
	hex_grid.clear_highlights()
	selection_marker.visible = false
	mode_label.text = "Esperando activación..."
	status_label.text = ""
	battle_ui.show_unit_info(null)

func _update_turn_ui() -> void:
	var next_unit := GameState.get_next_activating_unit()
	if next_unit != null and is_instance_valid(next_unit):
		mode_label.text = "Turno: %s (Jugador %d, Timeline %d)" % [
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id,
			next_unit.timeline_position
		]
	else:
		mode_label.text = "Turno: Esperando unidades..."

func _update_unit_info() -> void:
	battle_ui.show_unit_info(active_unit)

func _apply_demo_terrain() -> void:
	var water_ids := ["G06", "G07", "H06", "I06", "I07"]
	for id in water_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.WATER)

	var debris_ids := ["F08", "F09", "G09"]
	for id in debris_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.DEBRIS)

	var impassable_ids := ["D07", "D08", "E07"]
	for id in impassable_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.IMPASSABLE)
			t.set_base_state(HexTile.TileState.BLOCKED)
			t.set_tile_state(HexTile.TileState.BLOCKED)

	var minovsky_ids := ["J06", "J07", "K06"]
	for id in minovsky_ids:
		var t := hex_grid.get_tile(id)
		if t:
			t.set_terrain(TerrainTypes.TerrainType.MINOVSKY)

	var objective := hex_grid.get_tile("I08")
	if objective:
		objective.is_target = true
		objective.set_base_state(HexTile.TileState.OBJECTIVE)
		objective.set_tile_state(HexTile.TileState.OBJECTIVE)

# --- Botones de escena ---

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_reset_camera_pressed() -> void:
	var target_pos: Vector3 = Vector3.ZERO
	if active_unit != null and is_instance_valid(active_unit) and active_unit.current_tile and is_instance_valid(active_unit.current_tile):
		target_pos = active_unit.current_tile.global_position
	tactical_camera.focus_on(target_pos, false)
	tactical_camera.set_zoom(24.0)

func _on_toggle_coords_pressed() -> void:
	hex_grid.show_coordinates = not hex_grid.show_coordinates
	toggle_coords_button.text = "Tile IDs: ON" if hex_grid.show_coordinates else "Tile IDs: OFF"
