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

func setup(p_scene, p_hex_grid, p_movement_controller, p_combat_system) -> void:
	scene = p_scene
	hex_grid = p_hex_grid
	movement_controller = p_movement_controller
	combat_system = p_combat_system

## Selection guard + activation start. Replaces battle_scene._select_unit.
func handle_select_unit(p_unit) -> void:
	if p_unit == null:
		return

	# Click on currently active unit: refresh selection/range UI (do not re-activate).
	if scene.active_unit == p_unit:
		if p_unit.is_deployed and p_unit.current_tile:
			hex_grid.select_tile(p_unit.current_tile)
			scene.selection_marker.visible = true
			scene.selection_marker.global_position = p_unit.current_tile.global_position + Vector3(0, 0.06, 0)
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
	GameState.start_activation(p_unit)
	# La senal unit_activated se encarga de configurar active_unit, camara y rango.

## GameState.unit_activated handler: sets up the acting unit (camera, marker, range).
func on_unit_activated(p_unit) -> void:
	if p_unit == null:
		return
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
		scene.selection_marker.global_position = p_unit.current_tile.global_position + Vector3(0, 0.06, 0)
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