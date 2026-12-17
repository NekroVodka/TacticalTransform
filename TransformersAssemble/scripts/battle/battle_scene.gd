extends Node3D

const BattleUIControllerScript = preload("res://scripts/battle/battle_ui_controller.gd")
const BattleInputControllerScript = preload("res://scripts/battle/battle_input_controller.gd")
const BattleMovementControllerScript = preload("res://scripts/battle/battle_movement_controller.gd")
const BattleTurnControllerScript = preload("res://scripts/battle/battle_turn_controller.gd")


## Battle scene controller (único archivo: input, picking, movimiento, UI, Timeline).
## - Renderiza el tablero táctico (203 hexes)
## - Gestiona dos unidades (Autobot en A01, Decepticon en O14)
## - Solo se activa la unidad que le toca según GameState (Timeline)
## - Despliegue desde Base en la primera activación

@onready var board_manager: BoardManager = %BoardManager
@onready var hex_grid: HexGrid = %HexGrid
@onready var tactical_camera: TacticalCamera = %TacticalCamera
@onready var selection_marker: MeshInstance3D = %SelectionMarker

# UI
@onready var tile_info_label: RichTextLabel = %TileInfoLabel
@onready var unit_info_label: RichTextLabel = %UnitInfoLabel
@onready var controls_label: Label = %ControlsLabel
@onready var status_label: Label = %StatusLabel
@onready var mode_label: Label = %ModeLabel
@onready var back_button: Button = %BackButton
@onready var reset_camera_button: Button = %ResetCameraButton
@onready var toggle_coords_button: Button = %ToggleCoordsButton
@onready var cards_button: Button = %CardsButton
@onready var dash_button: Button = %DashButton
var ui_controller = null
var input_controller = null
var movement_controller = null
var turn_controller = null

# Estado de unidades
var units: Array[Unit] = []
var active_unit: Unit = null
var current_player_id: int = 1

# Bases de despliegue
var base_tile_p1: HexTile = null
var base_tile_p2: HexTile = null

# Estado de movimiento delegado a movement_controller

# Sistema de combate
var combat_system: CombatSystem

# Acción principal diferida: true si el movimiento en curso es un Dash
# que debe terminar la activación al completarse (regla GA).
var pending_action_end := false

# Arma equipada de la unidad activa (null = sin arma seleccionable)
var equipped_weapon = null

## Rango de ataque real: sale del arma equipada (fallback 1).
func _get_attack_range() -> int:
	if equipped_weapon != null and equipped_weapon.flechas_text == "":
		return equipped_weapon.flechas
	return 1

## Equipa la primera arma con rango confirmado (sin "SP") de la unidad activa.
func _equip_default_weapon() -> void:
	equipped_weapon = null
	if active_unit == null or active_unit.unit_data == null:
		ErrorLogger.log("[Equip] Sin unidad activa o sin unit_data.")
		return
	var weapons = active_unit.unit_data.weapons
	ErrorLogger.log("[Equip] %s: %d armas en la carta." % [active_unit.unit_data.display_name, weapons.size()])
	for w in weapons:
		ErrorLogger.log("[Equip]   arma: %s (flechas_text='%s')" % [w.display_name, str(w.flechas_text)])
		if w.flechas_text == "":
			equipped_weapon = w
			break
	ErrorLogger.log("[Equip] Equipada: %s" % ("null" if equipped_weapon == null else equipped_weapon.display_name))

## Cambia el arma equipada por índice (teclas 1/2). Rechaza rangos no confirmados.
func _select_weapon(index: int) -> void:
	if active_unit == null or active_unit.unit_data == null:
		return
	var weapons = active_unit.unit_data.weapons
	if index < 0 or index >= weapons.size():
		return
	var w = weapons[index]
	if w.flechas_text != "":
		status_label.text = "%s: rango no confirmado (%s). Arma no seleccionable." % [w.display_name, w.flechas_text]
		return
	equipped_weapon = w
	status_label.text = "Arma equipada: %s [TL %d / Rango %d / Fuerza %d]" % [
		w.display_name, w.cronometro, w.flechas, w.punio_impacto
	]
	_refresh_hud()

## Punto ÚNICO de ataque: valida enemigo/rango, resuelve y SIEMPRE termina la activación.
## Devuelve true si el clic queda consumido (ataque ejecutado o aviso de fuera de rango).
func _try_attack(enemy) -> bool:
	if active_unit == null or not active_unit.is_deployed:
		return false
	if enemy == null:
		return false
	# Garrison ALIADO: se rescata (adyacente + 2 TL), no se ataca (regla GA 14.3).
	if enemy is Garrison and enemy.owner_player_id == active_unit.owner_player_id:
		return _try_rescue_garrison(enemy)
	if enemy.owner_player_id == active_unit.owner_player_id:
		return false
	var dist := combat_system.hex_distance(active_unit.current_tile, enemy.current_tile)
	var attack_range := _get_attack_range()
	if dist > attack_range:
		status_label.text = "Fuera de rango de ataque (%d > %d)." % [dist, attack_range]
		return true
	# Regla GA de Engagement: una unidad Engaged DEBE atacar a un enemigo Engaged.
	if active_unit.is_engaged() and not active_unit.is_engaged_with(enemy):
		var engaged_names := []
		for e in active_unit.get_engaged_enemies():
			engaged_names.append(_actor_name(e))
		status_label.text = "%s esta Engaged: debe atacar a %s." % [
			_actor_name(active_unit),
			", ".join(engaged_names)
		]
		return true
	# Capturar referencias ANTES de resolver: las senales (muerte de unidad,
	# fin de activacion) pueden modificar active_unit/equipped_weapon durante
	# resolve_attack y end_activation. Accederlas despues dio error de Nil.
	var attacker_unit := active_unit
	var attacker_name := _actor_name(attacker_unit)
	var enemy_name := _actor_name(enemy)
	var weapon_name: String = equipped_weapon.display_name if equipped_weapon else "arma por defecto"
	combat_system.resolve_attack(attacker_unit, enemy, equipped_weapon)
	ErrorLogger.log("%s ataca a %s con %s" % [attacker_name, enemy_name, weapon_name])
	# Terminar activación después de atacar (cambia turno)
	if is_instance_valid(attacker_unit):
		GameState.end_activation(attacker_unit)
	return true

## Rescate de Garrison ALIADO (regla GA 14.3): unidad activa ADYACENTE + 2 TL -> 2 VP.
func _try_rescue_garrison(garrison) -> bool:
	if garrison.current_tile == null:
		return false
	var dist := combat_system.hex_distance(active_unit.current_tile, garrison.current_tile)
	if dist != 1:
		status_label.text = "Para rescatar, %s debe estar ADYACENTE al Garrison." % _actor_name(active_unit)
		return true
	var rescuer := active_unit
	GameState.register_rescue(rescuer.owner_player_id)
	GameState.pay_timeline_cost(rescuer, 2)
	GameState.add_vp(rescuer.owner_player_id, 2)
	status_label.text = "%s rescata un Garrison (+2 VP)." % _actor_name(rescuer)
	ErrorLogger.log("%s rescata un Garrison (+2 VP)." % _actor_name(rescuer))
	garrison.rescue()
	GameState.unregister_garrison(garrison)
	GameState.end_activation(rescuer)
	return true

## Nombre legible de un actor (Unidad o Garrison) sin asumir sus propiedades.
func _actor_name(actor) -> String:
	if actor == null:
		return "?"
	var data = actor.get("unit_data")
	if data != null:
		var unit_name: String = data.display_name
		return unit_name
	var actor_display = actor.get("display_name")
	if actor_display != null:
		var any_name: String = actor_display
		return any_name
	return "?"

## --- Tactics Cards (Grupo D) ---
## Juega una carta de la mano del jugador activo.
## Modelo del proyecto: Command/Response GRATIS y sin límite de usos (no salen
## de la mano). Las Attack (coste TL, un uso) llegarán con sus datos.
func play_card_from_hand(index: int) -> void:
	if active_unit == null:
		return
	var player_id := active_unit.owner_player_id
	var hand = GameState.get_hand(player_id)
	if index < 0 or index >= hand.size():
		return
	var card = hand[index]
	if card == null:
		return
	if card.effect_type == "response":
		status_label.text = "%s: las respuestas se jugaran en las ventanas de combate (nucleo D-2)." % card.display_name
		return
	if card.effect_kind == "move" or card.effect_kind == "fracture":
		# Ghost Step (selector de destino) y Armor Shatter (estados) -> D-2/D-3
		status_label.text = "%s: efecto pendiente de implementar (%s)." % [card.display_name, card.effect_kind]
		ErrorLogger.log("[Cards] %s pendiente: %s." % [card.display_name, card.effect_text])
		return
	if _apply_card_effect(card):
		GameState.note_card_played(player_id, card)
		# Regla del proyecto: TODAS las cartas son de un solo uso -> salen de la mano.
		hand.remove_at(index)
		status_label.text = "%s usa %s (carta gastada)." % [_actor_name(active_unit), card.display_name]
		ErrorLogger.log("[Cards] %s usa %s (carta gastada)." % [_actor_name(active_unit), card.effect_text])
		_refresh_hud()

## Aplica el efecto de una carta Command sobre la unidad activa.
func _apply_card_effect(card) -> bool:
	var unit = active_unit
	if unit == null or unit.unit_data == null:
		return false
	match card.effect_kind:
		"repair":
			var healed := mini(card.amount, unit.unit_data.hp_max - unit.hp)
			unit.hp += healed
			return true
		"upgrade_shield":
			unit.shield_upgrades += 1
			unit.shields_active += 1
			return true
		"upgrade_speed":
			unit.speed_upgrades += 1
			return true
		"upgrade_strength":
			unit.strength_upgrades += 1
			return true
		"energy":
			if GameState.get_rescues(unit.owner_player_id) < card.condition_rescues:
				status_label.text = "%s necesita %d+ Guarniciones rescatadas (tienes %d)." % [
					card.display_name, card.condition_rescues, GameState.get_rescues(unit.owner_player_id)
				]
				return false
			unit.energy += card.amount
			return true
	return false

func _ready() -> void:
	ui_controller = BattleUIControllerScript.new()
	ui_controller.setup(self)
	input_controller = BattleInputControllerScript.new()
	input_controller.setup(self, hex_grid)
	movement_controller = BattleMovementControllerScript.new()
	movement_controller.setup(self, hex_grid)
	_init_combat_system()
	turn_controller = BattleTurnControllerScript.new()
	turn_controller.setup(self, hex_grid, movement_controller, combat_system)
	_connect_signals()
	_setup_ui()
	_initialize_board_state()
	_apply_faction_theme_to_ui()
	_configure_ui_mouse_filters()
	ui_controller.fill_cards_glossary()

func _connect_signals() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reset_camera_button.pressed.connect(_on_reset_camera_pressed)
	toggle_coords_button.pressed.connect(_on_toggle_coords_pressed)
	cards_button.pressed.connect(_on_cards_pressed)
	dash_button.pressed.connect(_on_dash_pressed)

	# Señales del grid
	hex_grid.tile_selected.connect(_on_tile_selected)
	hex_grid.tile_hovered.connect(_on_tile_hovered)

	# Señales de GameState
	GameState.unit_activated.connect(_on_game_state_unit_activated)
	GameState.activation_ended.connect(_on_game_state_activation_ended)
	GameState.timeline_space_changed.connect(_on_timeline_space_changed)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.vp_changed.connect(_on_vp_changed)
	GameState.game_ended_signal.connect(_on_game_ended)

func _init_combat_system() -> void:
	combat_system = CombatSystem.new()
	combat_system.setup(hex_grid)
	add_child(combat_system)
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_finished.connect(_on_combat_finished)
	combat_system.combat_blocked.connect(_on_combat_blocked)
	combat_system.damage_applied.connect(_on_damage_applied)
	combat_system.unit_defeated.connect(_on_unit_defeated_from_combat)

func _setup_ui() -> void:
	ui_controller.setup_initial_ui()
	_update_unit_info()

func _initialize_board_state() -> void:
	# Validar grid
	var report: Dictionary = hex_grid.validate_grid()
	print("[BattleScene] Grid validation: ", report)
	status_label.text = "Grid: %d/%d tiles" % [int(report.get("tile_count", 0)), int(report.get("expected", 203))]

	# Limpiar estado de GameState al iniciar nueva batalla
	GameState.reset_for_new_battle()

	# Limpiar unidades locales
	units = []
	active_unit = null

	# Terreno de demostración
	_apply_demo_terrain()

	# Bases de despliegue (como ajedrez: cada jugador en su zona)
	base_tile_p1 = hex_grid.get_tile("A01")
	base_tile_p2 = hex_grid.get_tile("O14")

	# Vista inicial de camara
	tactical_camera.focus_on(Vector3.ZERO, true)
	tactical_camera.set_camera_angles(deg_to_rad(-35.0), deg_to_rad(-50.0))
	tactical_camera.set_zoom(24.0)

	# Crear unidades DESPLEGADAS en sus zonas (cartas .tres de la build 1.0)
	# Prototipo 3v3: escuadra Autobot (J1, columna A) vs escuadra Decepticon (J2, columna O).
	# Formato: [ruta del .tres, tile de despliegue]
	var squad_p1 := [
		["res://resources/units/optimus_prime.tres", "A01"],
		["res://resources/units/bumblebee.tres", "A02"],
		["res://resources/units/grimlock.tres", "A03"],
	]
	var squad_p2 := [
		["res://resources/units/megatron.tres", "O14"],
		["res://resources/units/starscream.tres", "O13"],
		["res://resources/units/soundwave.tres", "O12"],
	]
	for entry in squad_p1:
		var data: UnitData = load(entry[0]).duplicate()
		_spawn_unit(data, 1, hex_grid.get_tile(entry[1]))
	for entry in squad_p2:
		var data: UnitData = load(entry[0]).duplicate()
		_spawn_unit(data, 2, hex_grid.get_tile(entry[1]))

	# Garrisons del escenario (7 por jugador, regla GA 14.3)
	_spawn_garrisons()

	# Mejoras (9, boca abajo) y Energy (2) del escenario
	_spawn_map_tokens()

	# Mazos de Tactics (robo inicial de 3 por jugador)
	GameState.setup_decks()

	# Enfocar cámara en el centro del tablero
	tactical_camera.focus_on(Vector3.ZERO, true)
	tactical_camera.set_zoom(24.0)

	_update_turn_ui()
	_update_unit_info()
	_refresh_hud()

	# Auto-start first activation so the player can act immediately.
	var first_unit := GameState.get_next_activating_unit()
	if first_unit:
		_select_unit(first_unit)

func _spawn_unit(p_data: UnitData, p_owner: int, p_start_tile: HexTile) -> void:
	var unit_scene: PackedScene = load("res://scenes/units/unit.tscn")
	var unit_instance: Unit = unit_scene.instantiate() as Unit
	add_child(unit_instance)

	unit_instance.setup(p_data, p_owner, p_start_tile)
	unit_instance.is_deployed = true

	units.append(unit_instance)
	GameState.register_unit(unit_instance)

	# Conectar señales de la unidad
	unit_instance.unit_selected.connect(_select_unit)

## Garrisons del escenario Sleeping Leviathan: 7 por jugador en su zona
## (regla GA 14.3). Posiciones del prototipo: columnas A/B (J1) y N/O (J2).
func _spawn_garrisons() -> void:
	var p1_tiles := ["A04", "A05", "A06", "B04", "B05", "B06", "B07"]
	var p2_tiles := ["O09", "O10", "O11", "N08", "N09", "N10", "N11"]
	for id in p1_tiles:
		var t := hex_grid.get_tile(id)
		if t and not t.is_occupied:
			_spawn_garrison(1, t)
	for id in p2_tiles:
		var t := hex_grid.get_tile(id)
		if t and not t.is_occupied:
			_spawn_garrison(2, t)

func _spawn_garrison(p_owner: int, p_tile: HexTile) -> void:
	var garrison := Garrison.new()
	add_child(garrison)
	garrison.setup(p_owner, p_tile)
	GameState.register_garrison(garrison)

## Mejoras y Energy del escenario Sleeping Leviathan: 9 mejoras boca abajo
## (tipo aleatorio al recoger) + 2 fichas de Energy. Posiciones del
## prototipo: hexes libres de la zona centro.
func _spawn_map_tokens() -> void:
	var upgrade_ids := ["E08", "F06", "F07", "G05", "H05", "I09", "J08", "K07", "K08"]
	var energy_ids := ["F05", "I05"]
	for id in upgrade_ids:
		var t := hex_grid.get_tile(id)
		if t and not t.is_occupied:
			_spawn_map_token(0, t)
	for id in energy_ids:
		var t := hex_grid.get_tile(id)
		if t and not t.is_occupied:
			_spawn_map_token(1, t)

func _spawn_map_token(p_type: int, p_tile: HexTile) -> void:
	var token := MapToken.new()
	add_child(token)
	token.setup(p_type, p_tile)
	GameState.register_map_token(token)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			# Pass / End activation (turn rules delegated to turn_controller).
			if turn_controller.try_end_activation_pass():
				get_viewport().set_input_as_handled()
				return
		elif key.keycode == KEY_T:
			# ENERGIZE (regla GA: accion principal, 2 TL -> 1 Energy).
			if turn_controller.try_energize():
				get_viewport().set_input_as_handled()
				return
		elif key.keycode == KEY_SPACE:
			# Dash: acción principal (2 TL, 2 hex).
			if turn_controller.start_dash_mode():
				_update_actions_hud_text()
				get_viewport().set_input_as_handled()
				return
		elif key.keycode == KEY_ESCAPE:
			# Cancelar modo Dash.
			if turn_controller.cancel_dash_mode():
				_update_actions_hud_text()
				get_viewport().set_input_as_handled()
				return
		elif key.keycode == KEY_1 or key.keycode == KEY_2:
			# Cambiar arma equipada (índice 0/1 de la carta).
			if not movement_controller.is_moving:
				_select_weapon(key.keycode - KEY_1)
				get_viewport().set_input_as_handled()
				return
	if movement_controller.is_moving:
		return
	if event is InputEventMouseMotion:
		var hover_tile = input_controller.pick_tile_from_mouse(event.position)
		var hovered_unit = input_controller.pick_unit_from_mouse(event.position)
		if hovered_unit and hovered_unit.current_tile:
			hover_tile = hovered_unit.current_tile
		input_controller.update_hover(hover_tile)
		if hover_tile:
			_show_tile_info(hover_tile, true)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var clicked_unit = input_controller.pick_unit_from_mouse(mb.position)
			if clicked_unit:
				# Enemiga en rango: atacar por el punto ÚNICO (_try_attack termina activación)
				if active_unit and active_unit.is_deployed and clicked_unit.owner_player_id != active_unit.owner_player_id:
					if _try_attack(clicked_unit):
						return
				_select_unit(clicked_unit)
				return

			var clicked_tile = input_controller.pick_tile_from_mouse(mb.position)
			if clicked_tile:
				# Fallback: raycast fallo pero el tile esta ocupado -> clic de actor.
				var occupant = clicked_tile.occupying_unit
				if occupant is Unit or occupant is Garrison:
					if occupant is Garrison:
						if active_unit and active_unit.is_deployed:
							# Garrison: rescata (aliado) o ataca (enemigo); consume el clic.
							_try_attack(occupant)
							return
						status_label.text = "Selecciona tu unidad activa para interactuar con el Garrison."
						return
					if active_unit and active_unit.is_deployed and occupant.owner_player_id != active_unit.owner_player_id:
						if _try_attack(occupant):
							return
					_select_unit(occupant as Unit)
					return
				hex_grid.select_tile(clicked_tile)
				_on_tile_selected(clicked_tile)

func _pick_unit_from_mouse(mouse_pos: Vector2) -> Unit:
	return input_controller.pick_unit_from_mouse(mouse_pos)

func _pick_tile_from_mouse(mouse_pos: Vector2) -> HexTile:
	return input_controller.pick_tile_from_mouse(mouse_pos)

func _update_hover(new_tile: HexTile) -> void:
	input_controller.update_hover(new_tile)


func _select_unit(p_unit: Unit) -> void:
	# Turn rules delegated to turn_controller (step 5.4).
	turn_controller.handle_select_unit(p_unit)

# --- Se��ales de GameState ---

func _on_game_state_unit_activated(p_unit: Unit) -> void:
	# Regla GA: los Shields se reactivan al empezar la activacion.
	p_unit.begin_activation()
	# Turn setup delegated to turn_controller (step 5.4).
	turn_controller.on_unit_activated(p_unit)
	_equip_default_weapon()
	_refresh_hud()

func _on_game_state_activation_ended(p_unit: Unit) -> void:
	# Regla GA 14.4: resolver disputas de objetivos al terminar la activacion.
	GameState.resolve_objective_disputes(p_unit)
	# Turn transition delegated to turn_controller (step 5.4).
	turn_controller.on_activation_ended(p_unit)
	equipped_weapon = null
	_refresh_hud()

func _on_timeline_space_changed(space: int, phase: int) -> void:
	status_label.text = "Timeline: Phase %d, espacio %d" % [phase, space]
	_update_turn_ui()
	_refresh_hud()

func _on_phase_changed(phase: int) -> void:
	status_label.text = "Phase %d iniciada" % phase

func _on_vp_changed(_player_id: int, _vp: int) -> void:
	_refresh_hud()

func _on_game_ended(winner: int) -> void:
	if ui_controller:
		ui_controller.show_victory(winner, GameState.vp_player_1, GameState.vp_player_2)

# --- Selección de tile ---

func _on_tile_selected(tile: HexTile) -> void:
	if movement_controller.is_moving:
		return

	# Modo Dash activo: el clic se interpreta como destino de Dash.
	if turn_controller.dash_pending:
		if turn_controller.try_dash(tile):
			return

	_show_tile_info(tile, false)

	# Move selection marker
	selection_marker.visible = true
	selection_marker.global_position = HexTile.surface_position(tile) + Vector3(0, 0.06, 0)

	# Si hay unidad activa desplegada, interaccion primero (ataque/rescate/seleccion)
	if active_unit and active_unit.is_deployed:
		var occupant: Variant = tile.occupying_unit
		if occupant is Unit or occupant is Garrison:
			if occupant is Garrison:
				# Garrison: rescata si es aliado, ataca si es enemigo (consume el clic)
				_try_attack(occupant)
				return
			if occupant.owner_player_id != active_unit.owner_player_id:
				# Unidad enemiga: _try_attack resuelve o avisa de rango (consume el clic)
				_try_attack(occupant)
				return
			# Unidad aliada: seleccionarla
			_select_unit(occupant as Unit)
			return

	# Si hay unidad activa y el tile es de movimiento, moverla (prototipo: 1 avance por activacion)
	# Comprueba el registro LÓGICO del movement_controller (no el estado visual, que select_tile puede sobrescribir).
	if active_unit and active_unit.is_deployed and movement_controller.is_movement_tile(tile):
		if active_unit.has_moved:
			status_label.text = "%s ya se movio esta activacion. Ataca o pulsa Enter para terminar." % (active_unit.unit_data.display_name if active_unit.unit_data else "Unidad")
			return
		var path := _build_simple_path(active_unit.current_tile, tile, 3)
		if path.is_empty():
			status_label.text = "No hay camino vǭlido a %s." % tile.tile_id
			return
		active_unit.has_moved = true
		_start_move(path)
		return

	# Solo inspección
	# NO clear_highlights() global: borraría el rango/ataque y causaría parpadeo.
	# show_movement_range() ya limpia solo su propio rango (registro lógico).
	if active_unit:
		hex_grid.select_tile(active_unit.current_tile)
		_show_movement_range()
	else:
		hex_grid.clear_highlights()
	mode_label.text = "Mode: Inspección. Unidad activa: %s." % (active_unit.unit_data.display_name if active_unit else "Ninguna")
	status_label.text = "Selected tile: %s" % tile.tile_id

func _on_tile_hovered(tile: HexTile) -> void:
	if movement_controller.is_moving:
		return
	_show_tile_info(tile, true)

# --- Movimiento ---

func _show_movement_range() -> void:
	if active_unit == null or not active_unit.is_deployed:
		return
	# movement controller handles movement highlights/pathability; we keep attack highlights here for now.
	movement_controller.show_movement_range(active_unit)
	var attack_tiles: Array[HexTile] = []
	for u in units:
		if u.is_deployed and u.owner_player_id != active_unit.owner_player_id and u.current_tile:
			var dist := combat_system.hex_distance(active_unit.current_tile, u.current_tile)
			if dist <= _get_attack_range():
				attack_tiles.append(u.current_tile)
	# Garrisons ENEMIGOS en rango: tambien atacables (regla GA 14.3)
	for g in GameState.garrisons:
		if is_instance_valid(g) and g.is_alive() and g.owner_player_id != active_unit.owner_player_id and g.current_tile:
			var gdist := combat_system.hex_distance(active_unit.current_tile, g.current_tile)
			if gdist <= _get_attack_range():
				attack_tiles.append(g.current_tile)
	# Garrisons ALIADOS adyacentes: rescatables (regla GA 14.3)
	var rescue_tiles: Array[HexTile] = []
	for g in GameState.garrisons:
		if is_instance_valid(g) and g.is_alive() and g.owner_player_id == active_unit.owner_player_id and g.current_tile:
			var gdist := combat_system.hex_distance(active_unit.current_tile, g.current_tile)
			if gdist == 1:
				rescue_tiles.append(g.current_tile)
	hex_grid.highlight_tiles(rescue_tiles, HexTile.TileState.RESCUE)
	hex_grid.highlight_tiles(attack_tiles, HexTile.TileState.ATTACK)
	hex_grid.select_tile(active_unit.current_tile)

func _build_simple_path(start: HexTile, goal: HexTile, max_cost: int) -> Array[HexTile]:
	var owner_id := active_unit.owner_player_id if active_unit else 0
	return movement_controller.build_simple_path(start, goal, max_cost, false, owner_id)

func _start_move(path: Array[HexTile]) -> void:
	movement_controller.start_move(active_unit, path)

func _process(delta: float) -> void:
	movement_controller.process_move(delta, active_unit)

func _finish_move() -> void:
	movement_controller.finish_move(active_unit)
	# Dash como acción principal: al completar el movimiento, termina la activación.
	# (end_activation no suma +1 extra: el TL ya se pagó en try_dash.)
	if pending_action_end and active_unit:
		pending_action_end = false
		GameState.end_activation(active_unit)
	_refresh_hud()

# --- HUD: Timeline + acciones + log (refresco por eventos, no por frame) ---

func _refresh_hud() -> void:
	ui_controller.update_timeline_hud(active_unit)
	ui_controller.update_vp_display()
	ui_controller.refresh_hand(active_unit)
	ui_controller.update_objectives_hud()
	ui_controller.update_combat_log()
	_update_actions_hud_text()

func _update_actions_hud_text() -> void:
	if active_unit == null:
		ui_controller.update_actions_hud("Acciones: esperando activacion...")
		return
	if turn_controller.dash_pending:
		ui_controller.update_actions_hud("Modo Dash: clic en hex naranja (Esc cancela)")
		return
	var parts := []
	if not active_unit.has_moved:
		parts.append("Advance (%d hex)" % (3 + active_unit.speed_upgrades))
	# Regla GA Jumping: desde terreno elevado la unidad salta (pasa sobre
	# enemigos a menor elevacion; +1 movimiento solo al subir sobre el inicio).
	if active_unit.current_tile and active_unit.current_tile.elevation > 0:
		parts.append("Jump (saltar)")
	if not turn_controller.has_dashed:
		parts.append("Attack")
		parts.append("Dash (Space)")
		parts.append("Energize (T, 2 TL)")
	# Rescate disponible: Garrison aliado adyacente (regla GA 14.3)
	for g in GameState.garrisons:
		if is_instance_valid(g) and g.is_alive() and g.owner_player_id == active_unit.owner_player_id and g.current_tile:
			if combat_system.hex_distance(active_unit.current_tile, g.current_tile) == 1:
				parts.append("Rescate (clic en Garrison, 2 TL)")
				break
	parts.append("Pass (Enter)")
	var weapon_line := "Armas: -"
	if active_unit != null and active_unit.unit_data != null and not active_unit.unit_data.weapons.is_empty():
		var w_texts := []
		for i in range(active_unit.unit_data.weapons.size()):
			var w = active_unit.unit_data.weapons[i]
			var mark := ">" if equipped_weapon != null and w == equipped_weapon else " "
			var rng: String = w.flechas_text if w.flechas_text != "" else str(w.flechas)
			w_texts.append("%s[%d] %s (Rango %s / Fuerza %d dados / Coste TL %d)" % [mark, i + 1, w.display_name, rng, w.punio_impacto, w.cronometro])
		weapon_line = "Armas: " + "  ".join(w_texts)
	ui_controller.update_actions_hud("Acciones: " + " | ".join(parts) + "\n" + weapon_line)

func _deploy_unit_from_base(p_unit: Unit) -> void:
	var base := base_tile_p1 if p_unit.owner_player_id == 1 else base_tile_p2
	if base == null:
		status_label.text = "No se encontró base para despliegue del Jugador %d." % p_unit.owner_player_id
		return
	p_unit.place_on_tile(base)
	p_unit.is_deployed = true
	hex_grid.select_tile(base)
	selection_marker.visible = true
	selection_marker.global_position = HexTile.surface_position(base) + Vector3(0, 0.06, 0)
	_show_movement_range()
	mode_label.text = "%s desplegado en %s. Mueve a un hex verde." % [p_unit.unit_data.display_name, base.tile_id]
	status_label.text = "Desplegado: %s en %s" % [p_unit.unit_data.display_name, base.tile_id]
	_update_unit_info(p_unit)

# --- UI info ---

func _show_tile_info(tile: HexTile, hover: bool) -> void:
	ui_controller.show_tile_info(tile, hover, hex_grid)

func _update_unit_info(p_unit: Unit = null) -> void:
	ui_controller.update_unit_info(active_unit, p_unit)

func _update_turn_ui() -> void:
	var next_unit := GameState.get_next_activating_unit()
	ui_controller.update_turn_ui(next_unit)

func _deselect_unit() -> void:
	active_unit = null
	hex_grid.deselect()
	hex_grid.clear_highlights()
	# Limpiar también el registro LÓGICO de movimiento (evita clicks fantasma).
	if movement_controller:
		movement_controller.clear_movement_range()
	selection_marker.visible = false
	mode_label.text = "Esperando activación..."
	status_label.text = ""
	_update_unit_info()

# --- Señales de unidad ---

func _on_unit_selected_signal(p_unit: Unit) -> void:
	_select_unit(p_unit)

func _on_combat_started(attacker, target) -> void:
	status_label.text = "%s ataca a %s" % [_actor_name(attacker), _actor_name(target)]

func _on_combat_blocked(attacker, target, reason: String) -> void:
	status_label.text = "%s no puede atacar a %s: %s." % [
		_actor_name(attacker),
		_actor_name(target),
		reason
	]

func _on_combat_finished(attacker, target, damage_dealt: int, target_defeated: bool) -> void:
	ui_controller.update_combat_log()
	ui_controller.update_timeline_hud(active_unit)
	if target_defeated:
		status_label.text = "%s derrota a %s (%d daño)" % [_actor_name(attacker), _actor_name(target), damage_dealt]
	else:
		status_label.text = "%s inflige %d daño a %s" % [_actor_name(attacker), damage_dealt, _actor_name(target)]

func _on_damage_applied(actor, _damage: int, _hp_remaining: int) -> void:
	if actor is Unit:
		_update_unit_info(actor)

func _on_unit_defeated_from_combat(unit) -> void:
	if unit is Unit:
		status_label.text = "%s ha sido derrotado" % [_actor_name(unit)]
		if unit == active_unit:
			_deselect_unit()
		units.erase(unit)
		GameState.unregister_unit(unit)
		# VP por derrotar unidad enemiga (valor de su carta, regla GA 14.2)
		var opponent: int = 2 if unit.owner_player_id == 1 else 1
		var vp: int = unit.unit_data.vp_value if unit.unit_data else 0
		GameState.add_vp(opponent, vp)
		# Eliminar el nodo de la unidad muerta del tablero
		unit.queue_free()
	elif unit is Garrison:
		# Garrison enemigo derrotado: 2 VP para su rival (regla GA 14.3)
		var garrison_opponent: int = 2 if unit.owner_player_id == 1 else 1
		GameState.add_vp(garrison_opponent, 2)
		GameState.unregister_garrison(unit)
		status_label.text = "%s destruido (+2 VP)" % _actor_name(unit)
		ErrorLogger.log("%s destruido (+2 VP para Jugador %d)." % [_actor_name(unit), garrison_opponent])

# --- Botones de escena ---

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_reset_camera_pressed() -> void:
	var target := Vector3.ZERO
	if active_unit and active_unit.current_tile:
		target = active_unit.current_tile.global_position
	tactical_camera.focus_on(target, false)
	tactical_camera.set_camera_angles(deg_to_rad(-35.0), deg_to_rad(-50.0))
	tactical_camera.set_zoom(24.0)

func _on_toggle_coords_pressed() -> void:
	hex_grid.show_coordinates = not hex_grid.show_coordinates
	ui_controller.set_toggle_coords_text(hex_grid.show_coordinates)

func _on_cards_pressed() -> void:
	ui_controller.toggle_cards_glossary()

func _on_dash_pressed() -> void:
	# Dash como acción principal (2 TL, 2 hex). Misma ruta que la tecla Espacio.
	if turn_controller.start_dash_mode():
		_update_actions_hud_text()

func _apply_faction_theme_to_ui() -> void:
	ui_controller.apply_faction_theme()

func _configure_ui_mouse_filters() -> void:
	ui_controller.configure_mouse_filters()

# --- Demo terrain ---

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

	# Colina elevada junto al objetivo (nivel 1) con cima en I08 (nivel 2).
	# Permite probar: +1 Accuracy atacando desde altura, y LoS bloqueada por la loma.
	var elevated_ids := ["G08", "H07", "H08"]
	for id in elevated_ids:
		var t_elev := hex_grid.get_tile(id)
		if t_elev:
			t_elev.set_terrain(TerrainTypes.TerrainType.ELEVATED)
	var peak := hex_grid.get_tile("I08")
	if peak:
		peak.set_terrain(TerrainTypes.TerrainType.ELEVATED)
		peak.set_elevation_level(2)

	# Escenario Sleeping Leviathan: 4 objetivos neutrales (Secure Key Positions).
	# Valores de la ficha: objetivos 1-2 = 5 VP, objetivos 3-4 = 8 VP al final de cada fase.
	var obj_h08 := hex_grid.get_tile("H08")
	var obj_g08 := hex_grid.get_tile("G08")
	var obj_i08 := hex_grid.get_tile("I08")
	var obj_h09 := hex_grid.get_tile("H09")
	var objective_list: Array[HexTile] = []
	if obj_h08:
		obj_h08.setup_objective(5)
		objective_list.append(obj_h08)
	if obj_g08:
		obj_g08.setup_objective(5)
		objective_list.append(obj_g08)
	if obj_i08:
		obj_i08.setup_objective(8)
		objective_list.append(obj_i08)
	if obj_h09:
		obj_h09.setup_objective(8)
		objective_list.append(obj_h09)
	GameState.setup_objectives(objective_list)
