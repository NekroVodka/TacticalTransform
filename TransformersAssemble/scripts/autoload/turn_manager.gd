extends Node

## Gestión de turnos y Timeline separada de GameState.
## Responsabilidad única: decidir qué unidad activa cuándo.

signal turn_started(unit: Unit)
signal turn_ended(unit: Unit)

const TIMELINE_SPACES_PER_PHASE: int = 10
const TOTAL_PHASES: int = 2

var phase: int = 1
var current_timeline_space: int = 1
var current_player_id: int = 1
var last_player_to_act: int = 0
var units: Array[Unit] = []

func register_unit(unit: Unit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if not units.has(unit):
		units.append(unit)

func unregister_unit(unit: Unit) -> void:
	if unit == null:
		return
	units.erase(unit)

func cleanup_invalid_units() -> void:
	var valid: Array[Unit] = []
	for u in units:
		if is_instance_valid(u):
			valid.append(u)
	units = valid

func get_units_on_space(space: int) -> Array[Unit]:
	var result: Array[Unit] = []
	for u in units:
		if is_instance_valid(u) and u.timeline_position == space:
			result.append(u)
	return result

func _order_units_same_space(units_on_space: Array[Unit]) -> Array[Unit]:
	var p1: Array[Unit] = []
	var p2: Array[Unit] = []
	for u in units_on_space:
		if u.owner_player_id == 1:
			p1.append(u)
		else:
			p2.append(u)

	var result: Array[Unit] = []
	var first: int = 2 if last_player_to_act == 1 else 1
	var second: int = 1 if first == 2 else 2

	var first_list: Array[Unit] = p1 if first == 1 else p2
	var second_list: Array[Unit] = p1 if second == 1 else p2

	var max_len := maxi(first_list.size(), second_list.size())
	for i in range(max_len):
		if i < first_list.size():
			result.append(first_list[i])
		if i < second_list.size():
			result.append(second_list[i])
	return result

func get_next_activating_unit() -> Unit:
	cleanup_invalid_units()
	if units.is_empty():
		return null

	var start_space := current_timeline_space
	var iterations := 0
	var max_iterations := TIMELINE_SPACES_PER_PHASE * TOTAL_PHASES + 1

	while iterations < max_iterations:
		var units_here := get_units_on_space(current_timeline_space)
		if not units_here.is_empty():
			var ordered := _order_units_same_space(units_here)
			if ordered.size() > 0:
				return ordered[0]
		current_timeline_space += 1
		if current_timeline_space > TIMELINE_SPACES_PER_PHASE:
			current_timeline_space = 1
			phase += 1
			if phase > TOTAL_PHASES:
				phase = TOTAL_PHASES
		iterations += 1
		if current_timeline_space == start_space:
			break
	return null

func start_turn(unit: Unit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	current_player_id = unit.owner_player_id
	last_player_to_act = unit.owner_player_id
	turn_started.emit(unit)

func end_turn(unit: Unit) -> void:
	if unit == null:
		return
	last_player_to_act = unit.owner_player_id
	unit.timeline_position += 1
	if unit.timeline_position > TIMELINE_SPACES_PER_PHASE:
		unit.timeline_position = 1
		phase = 2
	turn_ended.emit(unit)
