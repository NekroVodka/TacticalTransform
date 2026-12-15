extends Node

## Estado global de la partida (Timeline, activaciones, VP, log).
## Sustituye la selección libre de unidades por activación regulada por la pista de Timeline.
## Autoload registrado en project.godot.

signal phase_changed(phase: int)
signal timeline_space_changed(space: int, phase: int)
signal unit_activated(unit: Unit)
signal activation_ended(unit: Unit)
signal vp_changed(player_id: int, vp: int)
signal game_ended_signal(winner_player_id: int)

# --- Configuración ---
const TIMELINE_SPACES_PER_PHASE: int = 10
const TOTAL_PHASES: int = 2

# --- Estado de partida ---
var phase: int = 1
var current_timeline_space: int = 1
var current_player_id: int = 1
var last_player_to_act: int = 0
var vp_player_1: int = 0
var vp_player_2: int = 0
var units: Array[Unit] = []
var game_log: Array[String] = []
var _game_ended: bool = false

func _ready() -> void:
	add_log("Partida iniciada. Phase %d, Timeline %d" % [phase, current_timeline_space])

# --- Registro de unidades ---

func register_unit(unit: Unit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if not units.has(unit):
		units.append(unit)
		add_log("Unidad registrada: %s (Jugador %d)" % [
			unit.unit_data.display_name if unit.unit_data else "?",
			unit.owner_player_id
		])

func unregister_unit(unit: Unit) -> void:
	if unit == null:
		return
	units.erase(unit)

# --- Limpieza de referencias muertas ---

func _cleanup_invalid_units() -> void:
	"""Elimina del array unidades que ya fueron liberadas (freed) al cambiar de escena."""
	var valid: Array[Unit] = []
	for u in units:
		if is_instance_valid(u):
			valid.append(u)
	units = valid

# --- Consultas de Timeline ---

func get_units_on_space(space: int) -> Array[Unit]:
	"""Devuelve todas las unidades válidas (desplegadas o en reserva) cuya ficha está en el espacio de Timeline dado."""
	var result: Array[Unit] = []
	for u in units:
		if is_instance_valid(u) and u.timeline_position == space:
			result.append(u)
	return result

func _order_units_same_space(units_on_space: Array[Unit]) -> Array[Unit]:
	"""Ordena unidades en el mismo espacio alternando entre jugadores.
	El jugador que actuó más recientemente (last_player_to_act) va último."""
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
	"""Devuelve la unidad que debe activar ahora según la pista de Timeline."""
	if _game_ended:
		return null

	# Limpiar referencias muertas antes de buscar
	_cleanup_invalid_units()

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
		# Avanzar al siguiente espacio
		current_timeline_space += 1
		if current_timeline_space > TIMELINE_SPACES_PER_PHASE:
			current_timeline_space = 1
			phase += 1
			if phase > TOTAL_PHASES:
				phase = TOTAL_PHASES
		iterations += 1
		if current_timeline_space == start_space:
			# Damos la vuelta completa y no hay unidades válidas
			break

	return null

# --- Avance de Timeline ---

func advance_timeline_space() -> void:
	current_timeline_space += 1
	if current_timeline_space > TIMELINE_SPACES_PER_PHASE:
		current_timeline_space = 1
		phase += 1
		if phase > TOTAL_PHASES:
			phase = TOTAL_PHASES
			_end_game()
		phase_changed.emit(phase)
	timeline_space_changed.emit(current_timeline_space, phase)
	add_log("Timeline avanza a Phase %d, espacio %d" % [phase, current_timeline_space])

func _end_game() -> void:
	_game_ended = true
	var winner := 1 if vp_player_1 > vp_player_2 else 2
	if vp_player_1 == vp_player_2:
		winner = last_player_to_act if last_player_to_act != 0 else 1
	game_ended_signal.emit(winner)
	add_log("Partida terminada. Ganador: Jugador %d" % winner)

# --- Costes de Timeline ---

func pay_timeline_cost(unit: Unit, cost: int) -> void:
	if unit == null or cost <= 0:
		return
	unit.timeline_position += cost
	if unit.timeline_position > TIMELINE_SPACES_PER_PHASE:
		unit.timeline_position = ((unit.timeline_position - 1) % TIMELINE_SPACES_PER_PHASE) + 1
		phase = 2  # simplificación: pasa a phase 2
	add_log("%s avanza %d en Timeline a %d (Phase %d)" % [
		unit.unit_data.display_name if unit.unit_data else "?",
		cost,
		unit.timeline_position,
		phase
	])

# --- Activaciones ---

func start_activation(unit: Unit) -> void:
	if _game_ended or unit == null:
		return
	current_player_id = unit.owner_player_id
	last_player_to_act = unit.owner_player_id
	unit_activated.emit(unit)
	add_log("Activando: %s (Jugador %d, Timeline %d)" % [
		unit.unit_data.display_name if unit.unit_data else "?",
		unit.owner_player_id,
		unit.timeline_position
	])

func end_activation(unit: Unit) -> void:
	if _game_ended or unit == null:
		return
	last_player_to_act = unit.owner_player_id
	# Advance no cuesta TL, pero terminar activación avanza 1 espacio por defecto (prototipo Grupo B)
	unit.timeline_position += 1
	if unit.timeline_position > TIMELINE_SPACES_PER_PHASE:
		unit.timeline_position = 1
		phase = 2
	activation_ended.emit(unit)
	add_log("Activación terminada: %s. Timeline ahora %d (Phase %d)" % [
		unit.unit_data.display_name if unit.unit_data else "?",
		unit.timeline_position,
		phase
	])

# --- Puntos de victoria ---

func add_vp(player_id: int, amount: int) -> void:
	if player_id == 1:
		vp_player_1 += amount
	else:
		vp_player_2 += amount
	var total := vp_player_1 if player_id == 1 else vp_player_2
	vp_changed.emit(player_id, total)
	add_log("Jugador %d gana %d VP (total %d)" % [player_id, amount, total])

func get_vp(player_id: int) -> int:
	return vp_player_1 if player_id == 1 else vp_player_2

# --- Log ---

func add_log(message: String) -> void:
	game_log.append(message)
	print("[GameState] %s" % message)
