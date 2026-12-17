extends RefCounted

## Turn rules controller (incremental extraction, step 5.4).
## Owns: activation flow, who may activate (Timeline), Pass (Enter), transition to next unit.
## Does NOT own: movement (movement_controller), UI setup (ui_controller),
## picking (input_controller), combat resolution (combat_system).
##
## Prototype rule (Gundam Assemble, BITACORA.md Seccion 10):
## 1 activation = optional Advance (1 move, TL 0) + 1 primary action (Attack or Pass).
## Attack pays weapon TL cost then ends activation; Pass ends and advances TL +1.

var scene
var hex_grid
var movement_controller
var combat_system

## Estado de la activación actual (regla prototipo GA).
var dash_pending := false   # true cuando el jugador activó el modo Dash
var has_dashed := false     # true si ya ejecutó Dash esta activación (máx. 1 acción)

## Coste TL del Dash (regla GA prototipo).
const DASH_TL_COST: int = 2

func setup(p_scene, p_hex_grid, p_movement_controller, p_combat_system) -> void:
	scene = p_scene
	hex_grid = p_hex_grid
	movement_controller = p_movement_controller
	combat_system = p_combat_system

## Resetea los flags por activación (llamado en cada activación).
func reset_activation_flags() -> void:
	dash_pending = false
	has_dashed = false
	scene.pending_action_end = false

## Selection guard + activation start. Replaces battle_scene._select_unit.
func handle_select_unit(p_unit) -> void:
	if p_unit == null:
		return

	# Click on currently active unit: refresh selection/range UI (do not re-activate).
	if scene.active_unit == p_unit:
		if p_unit.is_deployed and p_unit.current_tile:
			hex_grid.select_tile(p_unit.current_tile)
			scene.selection_marker.visible = true
			scene.selection_marker.global_position = HexTile.surface_position(p_unit.current_tile) + Vector3(0, 0.06, 0)
			scene._show_movement_range()
		scene._update_unit_info(p_unit)
		scene.status_label.text = "Unidad activa: %s" % (p_unit.unit_data.display_name if p_unit.unit_data else "?")
		return

	# If another unit is already active, block switching.
	if scene.active_unit != null and scene.active_unit != p_unit:
		scene.status_label.text = "Ya hay una unidad activa: %s. No es el turno de %s." % [
			scene.active_unit.unit_data.display_name if scene.active_unit.unit_data else "?",
			p_unit.unit_data.display_name if p_unit.unit_data else "?"
		]
		scene._update_unit_info(p_unit)
		return

	# Only the Timeline-selected unit may activate.
	var next_unit = GameState.get_next_activating_unit()
	if next_unit and p_unit != next_unit:
		scene.status_label.text = "No es el turno de %s. Le toca a %s (Jugador %d)." % [
			p_unit.unit_data.display_name if p_unit.unit_data else "?",
			next_unit.unit_data.display_name if next_unit else "?",
			next_unit.owner_player_id
		]
		scene._update_unit_info(p_unit)
		return

	# Reset per-activation action flags (prototype rule).
	p_unit.has_moved = false
	reset_activation_flags()
	GameState.start_activation(p_unit)
	# La senal unit_activated se encarga de configurar active_unit, camara y rango.

## GameState.unit_activated handler: sets up the acting unit (camera, marker, range).
func on_unit_activated(p_unit) -> void:
	if p_unit == null:
		return
	reset_activation_flags()
	scene.active_unit = p_unit
	scene.current_player_id = p_unit.owner_player_id
	scene._update_turn_ui()

	# Si no esta desplegada, desplegar automaticamente en su base (primera activacion)
	if not p_unit.is_deployed:
		scene._deploy_unit_from_base(p_unit)
		return

	if p_unit.current_tile:
		scene.tactical_camera.focus_on(p_unit.current_tile.global_position, false)
		hex_grid.select_tile(p_unit.current_tile)
		scene.selection_marker.visible = true
		scene.selection_marker.global_position = HexTile.surface_position(p_unit.current_tile) + Vector3(0, 0.06, 0)
		scene._show_movement_range()
		scene._update_unit_info(p_unit)

## GameState.activation_ended handler: transition to next alive unit by Timeline.
func on_activation_ended(p_unit) -> void:
	if scene.active_unit == p_unit:
		scene._deselect_unit()

	# Pick next unit; do not re-activate the same unit if another is alive.
	var next_unit = GameState.get_next_activating_unit(p_unit)
	if next_unit == null or next_unit == p_unit:
		next_unit = null
		for u in scene.units:
			if is_instance_valid(u) and u != p_unit and u.is_alive():
				next_unit = u
				break

	if next_unit and is_instance_valid(next_unit):
		next_unit.has_moved = false
		# Start next activation directly (bypass manual-selection guard).
		GameState.start_activation(next_unit)
	else:
		scene._update_turn_ui()
		scene.mode_label.text = "No hay unidad siguiente."

## Manual Pass (Enter key): ends the current activation. Returns true if consumed.
func try_end_activation_pass() -> bool:
	if scene.active_unit and not movement_controller.is_moving:
		scene.status_label.text = "Activacion terminada manualmente (Pass)."
		GameState.end_activation(scene.active_unit)
		return true
	return false

## Accion principal ENERGIZE (regla GA: 2 TL -> 1 Energy). Termina la activacion.
func try_energize() -> bool:
	if scene.active_unit == null or movement_controller.is_moving:
		return false
	var unit = scene.active_unit
	GameState.pay_timeline_cost(unit, 2)
	unit.energy += 1
	var unit_name = unit.unit_data.display_name if unit.unit_data else "Unidad"
	scene.status_label.text = "%s gana 1 Energy (Energize, 2 TL)." % unit_name
	ErrorLogger.log("%s usa Energize: +1 Energy por 2 TL." % unit_name)
	scene._update_unit_info(unit)
	GameState.end_activation(unit)
	return true

## Activa el modo Dash (tecla/botón). Muestra rango 2 en naranja.
## Regla GA: Dash = acción principal, 2 hex, coste TL 2. Máx. 1 por activación.
func start_dash_mode() -> bool:
	if scene.active_unit == null:
		return false
	if movement_controller.is_moving:
		return false
	if has_dashed:
		scene.status_label.text = "%s ya uso Dash esta activacion. Ataca o pulsa Enter para terminar." % (
			scene.active_unit.unit_data.display_name if scene.active_unit.unit_data else "Unidad"
		)
		return false
	dash_pending = true
	# Intercambio visual: fuera Advance (verde), dentro Dash (naranja).
	movement_controller.clear_movement_range()
	movement_controller.show_dash_range(scene.active_unit)
	scene.status_label.text = "Modo Dash: clic en hex naranja (2 TL, 2 hex). Enter pasa turno."
	scene.mode_label.text = "Mode: Dash (2 TL)"
	return true

## Cancela el modo Dash y vuelve al rango de Advance.
func cancel_dash_mode() -> bool:
	if not dash_pending:
		return false
	dash_pending = false
	movement_controller.clear_dash_range()
	movement_controller.show_movement_range(scene.active_unit)
	scene.status_label.text = "Dash cancelado. Mueve, ataca o pulsa Enter."
	scene.mode_label.text = "Mode: Select Unit"
	return true

## Ejecuta Dash sobre el tile clickeado. Devuelve true si consumió el clic.
## Paga 2 TL, mueve (reusando la animación de movement_controller) y
## termina la activación al completarse (pending_action_end).
func try_dash(tile) -> bool:
	if not dash_pending or tile == null:
		return false
	dash_pending = false
	if not movement_controller.is_dash_tile(tile):
		# Clic fuera de rango Dash: cancela modo y deja seguir el flujo normal.
		cancel_dash_mode()
		return false
	var unit = scene.active_unit
	if unit == null:
		return false
	var path = scene._build_simple_path(unit.current_tile, tile, 2)
	if path.is_empty():
		scene.status_label.text = "No hay camino de Dash valido a %s." % tile.tile_id
		cancel_dash_mode()
		return true
	# Pagar TL del arma/acción ANTES de mover (regla GA).
	GameState.pay_timeline_cost(unit, DASH_TL_COST)
	has_dashed = true
	movement_controller.clear_all_ranges()
	scene.pending_action_end = true
	scene._start_move(path)
	scene.status_label.text = "Dash: %s avanza 2 hex (2 TL)." % (
		unit.unit_data.display_name if unit.unit_data else "Unidad"
	)
	return true