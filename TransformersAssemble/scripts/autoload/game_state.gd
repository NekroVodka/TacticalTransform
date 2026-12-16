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
# Unidades que ya activaron en el espacio actual del puntero (se limpia al
# avanzar de espacio). Marca por espacio, no por unidad.
var _units_acted_in_space: Array[Unit] = []

func _ready() -> void:
	add_log("Partida iniciada. Phase %d, Timeline %d" % [phase, current_timeline_space])

func reset_for_new_battle() -> void:
	_cleanup_invalid_units()
	units.clear()
	phase = 1
	current_timeline_space = 1
	current_player_id = 1
	last_player_to_act = 0
	vp_player_1 = 0
	vp_player_2 = 0
	game_log.clear()
	_game_ended = false
	_units_acted_in_space.clear()
	add_log("Nueva batalla. Phase %d, Timeline %d" % [phase, current_timeline_space])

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

func get_next_activating_unit(exclude_unit: Unit = null) -> Unit:
	"""Devuelve la unidad que debe activar ahora segun la pista de Timeline.
	Consulta PURA (no muta el puntero): barre hacia adelante desde el espacio
	actual saltando los espacios agotados y las unidades ya activadas en el
	espacio actual del puntero. El puntero lo mueve end_activation."""
	if _game_ended:
		return null

	_cleanup_invalid_units()
	if units.is_empty():
		return null

	var space := current_timeline_space
	var iterations := 0
	var max_iterations := TIMELINE_SPACES_PER_PHASE * TOTAL_PHASES + 1
	while iterations < max_iterations:
		if space == current_timeline_space:
			# En el espacio del puntero: excluir las ya activadas en el.
			var pending := _pending_units_in_space(space, exclude_unit)
			if not pending.is_empty():
				var ordered := _order_units_same_space(pending)
				if ordered.size() > 0:
					return ordered[0]
		else:
			# Espacios posteriores: nadie ha activado aun en ellos.
			var units_here := get_units_on_space(space)
			if exclude_unit != null and is_instance_valid(exclude_unit):
				var filtered: Array[Unit] = []
				for u in units_here:
					if u != exclude_unit:
						filtered.append(u)
				units_here = filtered
			if not units_here.is_empty():
				var ordered := _order_units_same_space(units_here)
				if ordered.size() > 0:
					return ordered[0]
		space += 1
		if space > TIMELINE_SPACES_PER_PHASE:
			space = 1
		iterations += 1
		if space == current_timeline_space:
			break

	return null

## Unidades pendientes de activar en un espacio: excluye las que ya actuaron
## en el espacio del puntero (marca por espacio) y la unidad excluida.
func _pending_units_in_space(space: int, exclude_unit: Unit) -> Array[Unit]:
	var result: Array[Unit] = []
	# Limpiar referencias invalidas de las marcas (unidad derrotada/liberada).
	var valid_acted: Array[Unit] = []
	for a in _units_acted_in_space:
		if is_instance_valid(a):
			valid_acted.append(a)
	_units_acted_in_space = valid_acted
	for u in get_units_on_space(space):
		if valid_acted.has(u):
			continue
		if exclude_unit != null and u == exclude_unit:
			continue
		result.append(u)
	return result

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
	while unit.timeline_position > TIMELINE_SPACES_PER_PHASE:
		unit.timeline_position -= TIMELINE_SPACES_PER_PHASE
	# El puntero global NO se mueve: lo mueve end_activation al agotar el espacio.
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
	# El puntero global marca el espacio donde ESTA la unidad activa (nunca su
	# posicion futura: eso era el bug que desordenaba las activaciones).
	current_timeline_space = unit.timeline_position
	# Marca: esta unidad ya activo en el espacio actual del puntero.
	if not _units_acted_in_space.has(unit):
		_units_acted_in_space.append(unit)
	if unit.has_method("set_meta"):
		unit.set_meta("tl_start", unit.timeline_position)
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
	# Prototype rule:
	# - If an action already paid TL cost (attack etc.), do not add extra.
	# - If no TL was spent (move/pass), advance by 1 as a minimal pass.
	var start_tl := int(unit.get_meta("tl_start")) if unit.has_meta("tl_start") else -1
	if start_tl == unit.timeline_position:
		unit.timeline_position += 1
		if unit.timeline_position > TIMELINE_SPACES_PER_PHASE:
			unit.timeline_position = 1
	if unit.has_meta("tl_start"):
		unit.remove_meta("tl_start")
	add_log("Activacion terminada: %s. Timeline ahora %d (Phase %d)" % [
		unit.unit_data.display_name if unit.unit_data else "?",
		unit.timeline_position,
		phase
	])
	activation_ended.emit(unit)
	# El puntero solo avanza cuando el espacio actual queda agotado (regla GA).
	_advance_pointer_past_cleared_spaces()

## Avanza el puntero global mientras el espacio actual no tenga unidades
## pendientes. Limpia las marcas de activacion al cambiar de espacio.
func _advance_pointer_past_cleared_spaces() -> void:
	var guard := 0
	while guard < TIMELINE_SPACES_PER_PHASE * TOTAL_PHASES + 2:
		if _game_ended:
			return
		if not _pending_units_in_space(current_timeline_space, null).is_empty():
			return
		_units_acted_in_space.clear()
		advance_timeline_space()
		guard += 1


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
