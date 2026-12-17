extends RefCounted

## UI helper for battle scene (incremental extraction).

var _scene: Node = null
var _title_label: Label
var _controls_label: Label
var _status_label: Label
var _mode_label: Label
var _tile_info_label: RichTextLabel
var _unit_info_label: RichTextLabel
var _toggle_coords_button: Button
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _bottom_panel: PanelContainer
var _ui_root: Node
var _actions_label: Label
var _timeline_bar: HBoxContainer
var _combat_log_label: RichTextLabel
var _objectives_label: RichTextLabel
var _hand_box: HBoxContainer
var _hand_buttons: Array = []
var _hand_title: Label
var _hand_info_label: RichTextLabel
var _cards_button: Button
var _cards_panel: PanelContainer
var _cards_label: RichTextLabel
var _cards_close_button: Button
# Unidad activa de la última refrescada (para el hover de cartas).
var _last_active_unit = null
var _timeline_space_boxes := []
var _timeline_built := false

const TIMELINE_HUD_SPACES: int = 10

func setup(scene: Node) -> void:
	_scene = scene
	_controls_label = scene.get_node("%ControlsLabel")
	_title_label = scene.get_node("%TitleLabel")
	_status_label = scene.get_node("%StatusLabel")
	_mode_label = scene.get_node("%ModeLabel")
	_tile_info_label = scene.get_node("%TileInfoLabel")
	_unit_info_label = scene.get_node("%UnitInfoLabel")
	_toggle_coords_button = scene.get_node("%ToggleCoordsButton")
	_left_panel = scene.get_node("%LeftPanel")
	_right_panel = scene.get_node("%RightPanel")
	_bottom_panel = scene.get_node("%BottomPanel")
	_ui_root = scene.get_node("UI")
	_actions_label = scene.get_node("%ActionsLabel")
	_timeline_bar = scene.get_node("%TimelineBar")
	_combat_log_label = scene.get_node("%CombatLogLabel")
	_objectives_label = scene.get_node("%ObjectivesLabel")
	_hand_box = scene.get_node("%HandBox")
	_hand_info_label = scene.get_node("%HandInfoLabel")
	_cards_button = scene.get_node("%CardsButton")
	_cards_panel = scene.get_node("%CardsPanel")
	_cards_label = scene.get_node("%CardsLabel")
	_cards_close_button = scene.get_node("%CardsCloseButton")
	if _cards_close_button != null:
		_cards_close_button.pressed.connect(toggle_cards_glossary)
	_build_hand_buttons()

func setup_initial_ui() -> void:
	_controls_label.text = "LMB: select/move/attack/rescue | Space: Dash (2 TL) | T: Energize (2 TL) | Enter: pass | Esc: cancel Dash | RMB drag: orbit | MMB drag: pan | WASD: pan | Q/E: rotate | Wheel/R/F: zoom"
	_status_label.text = "Prototipo: mueve (1 casilla/rango) y luego ataca o pulsa Enter para pasar."
	_mode_label.text = "Esperando activacion..."
	_unit_info_label.text = "[b]Ninguna unidad activa[/b]"

func apply_faction_theme() -> void:
	var c := GameSettings.get_theme_colors()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(c["panel"]).darkened(0.1)
	panel_style.border_color = Color(c["accent"])
	panel_style.set_border_width_all(1)
	panel_style.set_content_margin_all(8)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.corner_radius_bottom_right = 6
	for panel in [_left_panel, _right_panel, _bottom_panel]:
		(panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)

	_mode_label.add_theme_color_override("font_color", c["accent"])
	_status_label.add_theme_color_override("font_color", c["text"])
	_controls_label.add_theme_color_override("font_color", c["text_muted"])
	_tile_info_label.add_theme_color_override("default_color", c["text"])
	_unit_info_label.add_theme_color_override("default_color", c["text"])

func configure_mouse_filters() -> void:
	_apply_mouse_filter_recursive(_ui_root)

func _apply_mouse_filter_recursive(node: Node) -> void:
	if node is BaseButton:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Range:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is LineEdit or node is TextEdit:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	elif node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_apply_mouse_filter_recursive(child)

func set_status(text: String) -> void:
	_status_label.text = text

func set_mode(text: String) -> void:
	_mode_label.text = text

func set_toggle_coords_text(show: bool) -> void:
	_toggle_coords_button.text = "Tile IDs: ON" if show else "Tile IDs: OFF"

func set_unit_info_text(text: String) -> void:
	_unit_info_label.text = text

func set_tile_info_text(text: String) -> void:
	_tile_info_label.text = text

func show_tile_info(tile, hover: bool, hex_grid) -> void:
	if tile == null:
		return
	var prefix := "[b]Hovered Tile[/b]\n" if hover else "[b]Selected Tile[/b]\n"
	var neighbors = hex_grid.get_neighbor_ids(tile.tile_id)
	var neighbors_text := ", ".join(neighbors) if neighbors.size() > 0 else "None"
	var unit_hint := ""
	# Ficha de mapa en el tile (mejora boca abajo / energia)
	var map_token = GameState.get_token_on_tile(tile)
	if map_token != null:
		unit_hint += "\nContiene: %s" % map_token.get_display_text()
	if tile.occupying_unit is Unit:
		var u = tile.occupying_unit
		unit_hint = "\nUnit on tile: %s (Player %d)" % [u.unit_data.display_name, u.owner_player_id]
	elif tile.occupying_unit is Garrison:
		var g = tile.occupying_unit
		var viewer = _scene.active_unit if _scene != null else null
		var side = "enemigo"
		if viewer != null and g.owner_player_id == viewer.owner_player_id:
			side = "aliado"
		unit_hint = "\nGarrison %s (Jugador %d)" % [side, g.owner_player_id]
	var info := ""
	info += prefix
	info += "ID: %s\n" % tile.tile_id
	info += "Column: %s  Row: %d\n" % [String.chr(65 + tile.column_index), tile.row_index + 1]
	info += "Axial: (q=%d, r=%d)\n" % [tile.axial_coordinates.x, tile.axial_coordinates.y]
	info += "World: (%.2f, %.2f, %.2f)\n" % [tile.global_position.x, tile.global_position.y, tile.global_position.z]
	info += "Terrain: %s\n" % TerrainTypes.get_terrain_name(tile.terrain_type)
	info += "Elevation: %d\n" % tile.elevation
	info += "Passable: %s\n" % ("Yes" if tile.is_passable else "No")
	info += "Occupied: %s\n" % ("Yes" if tile.is_occupied else "No")
	info += "Neighbors (%d): %s" % [neighbors.size(), neighbors_text]
	info += unit_hint
	_tile_info_label.text = info

func update_unit_info(active_unit, p_unit = null) -> void:
	var u = p_unit if p_unit else active_unit
	if u == null:
		_unit_info_label.text = "[b]Ninguna unidad activa[/b]"
		return
	var tile_text = u.current_tile.tile_id if u.current_tile else "Reserva"
	var deployed = "Desplegado" if u.is_deployed else "En reserva"
	var faction_name = "Autobots" if u.owner_player_id == 1 else "Decepticons"
	var info := "[b]%s[/b]  [%s]\nJugador: %d\nEstado: %s\nHP: %d / %d\nTimeline: %d\nTile: %s (Elev. %d)" % [
		u.unit_data.display_name if u.unit_data else "Unknown",
		faction_name,
		u.owner_player_id,
		deployed,
		u.hp,
		u.unit_data.hp_max if u.unit_data else 0,
		u.timeline_position,
		tile_text,
		u.current_tile.elevation if u.current_tile else 0
	]
	# Mejoras y Energy (reglas GA Upgrades/Energy)
	var upg := ""
	if u.shield_upgrades > 0:
		upg += "%d Shield (%d act)  " % [u.shield_upgrades, u.shields_active]
	if u.speed_upgrades > 0:
		upg += "%d Speed  " % u.speed_upgrades
	if u.strength_upgrades > 0:
		upg += "%d Strength  " % u.strength_upgrades
	info += "\nMejoras: %s| Energy: %d" % [upg if upg != "" else "-", u.energy]
	# Engagement (regla GA): adyacente a enemigo a la misma elevacion.
	if u.is_engaged():
		info += "\n[color=#ff9040]ENGAGED (debe atacar en melee)[/color]"
	# Tarjeta de armas con nombres completos (sin siglas tipo R7/F5/TL3)
	if u.unit_data != null and not u.unit_data.weapons.is_empty():
		info += "\n[b]Armas:[/b]"
		var equipped = _scene.equipped_weapon if _scene != null and "equipped_weapon" in _scene else null
		for i in range(u.unit_data.weapons.size()):
			var w = u.unit_data.weapons[i]
			var mark = "* " if w == equipped else "  "
			var rng_text = "Rango: %s" % (w.flechas_text + " (sin confirmar)" if w.flechas_text != "" else "%d hex" % w.flechas)
			info += "\n%s%d. %s\n     %s | Fuerza: %d dados | Coste TL: %d" % [
				mark, i + 1, w.display_name, rng_text, w.punio_impacto, w.cronometro
			]
		info += "\n(* = arma equipada)"
	_unit_info_label.text = info

func update_turn_ui(next_unit) -> void:
	if next_unit:
		_mode_label.text = "Turno: %s (Jugador %d, Timeline %d)" % [
			next_unit.unit_data.display_name if next_unit.unit_data else "?",
			next_unit.owner_player_id,
			next_unit.timeline_position
		]
	else:
		_mode_label.text = "Turno: Esperando unidades..."

## Contador de VP siempre visible en la barra superior.
func update_vp_display() -> void:
	if _title_label == null:
		return
	_title_label.text = "TACTICAL BOARD   |   VP: %d - %d" % [GameState.vp_player_1, GameState.vp_player_2]

## Crea los botones de mano UNA sola vez (persistentes). Así no hay carreras
## con queue_free ni lambdas sobre variables de bucle: el índice va fijado
## con bind() y el botón no se destruye nunca.
func _build_hand_buttons() -> void:
	if _hand_box == null or not _hand_buttons.is_empty():
		return
	_hand_title = Label.new()
	_hand_title.add_theme_font_size_override("font_size", 14)
	_hand_box.add_child(_hand_title)
	for i in range(GameState.HAND_MAX):
		var button := Button.new()
		button.custom_minimum_size = Vector2(235, 34)
		button.visible = false
		button.pressed.connect(_scene.play_card_from_hand.bind(i))
		button.mouse_entered.connect(_on_hand_card_hover.bind(i))
		_hand_box.add_child(button)
		_hand_buttons.append(button)

## Hover sobre una carta de la mano: muestra el efecto completo (igual que
## pasar el ratón por una unidad).
func _on_hand_card_hover(i: int) -> void:
	if _hand_info_label == null or _last_active_unit == null:
		return
	var hand = GameState.get_hand(_last_active_unit.owner_player_id)
	if i < 0 or i >= hand.size():
		return
	var card = hand[i]
	if card == null:
		return
	var type_text = "Command" if card.effect_type == "command" else "Response"
	var extra = ""
	if card.effect_type == "response":
		extra = "\n[i]Se jugara en las ventanas de combate (nucleo D-2).[/i]"
	elif card.effect_kind == "move" or card.effect_kind == "fracture":
		extra = "\n[i]Efecto pendiente de implementar (nucleo D-2/D-3).[/i]"
	elif card.condition_rescues > 0:
		extra = "\n[i]Requiere %d+ Guarniciones rescatadas.[/i]" % card.condition_rescues
	_hand_info_label.text = "[b]%s[/b] (%s)\n%s%s" % [card.display_name, type_text, card.effect_text, extra]

## Mano del jugador activo: actualiza los botones persistentes (no los destruye).
## Command/Response son gratis y sin límite de usos: NUNCA salen de la mano.
func refresh_hand(active_unit) -> void:
	if _hand_buttons.is_empty():
		return
	_last_active_unit = active_unit
	for button in _hand_buttons:
		button.visible = false
	if active_unit == null:
		if _hand_title != null:
			_hand_title.text = ""
		return
	var player_id = active_unit.owner_player_id
	var hand = GameState.get_hand(player_id)
	if _hand_title != null:
		_hand_title.text = "Mano J%d:" % player_id
	for i in range(hand.size()):
		if i >= _hand_buttons.size():
			break
		var card = hand[i]
		if card == null:
			continue
		var button = _hand_buttons[i]
		button.text = card.get_short_text()
		button.tooltip_text = card.effect_text
		button.visible = true

## Glosario de cartas: lista las 12 cartas conocidas con su efecto original.
func fill_cards_glossary() -> void:
	if _cards_label == null:
		return
	var text = "[b]Glosario de cartas (12 conocidas)[/b]\n"
	var db = TacticsCardData.build_database()
	for card_id in db.keys():
		var card = db[card_id]
		var type_text = "Command" if card.effect_type == "command" else "Response"
		text += "\n[b]%s[/b] (%s): %s" % [card.display_name, type_text, card.effect_text]
	text += "\n\n[i]Command/Response: gratis y sin limite de usos (no salen de la mano). Las cartas Attack (coste TL, un uso) se anadiran cuando lleguen sus datos.[/i]"
	_cards_label.text = text

## Muestra/oculta el glosario de cartas (botón "Cartas" de la barra superior).
func toggle_cards_glossary() -> void:
	if _cards_panel == null:
		return
	_cards_panel.visible = not _cards_panel.visible

## Panel de objetivos siempre visible: VP de ambos jugadores + estado de cada
## objetivo (fichas de color por duenio: J1 rojo, J2 morado, neutro gris).
func update_objectives_hud() -> void:
	if _objectives_label == null:
		return
	var text := "VP:  [color=#ff6b6b]%d[/color]  -  [color=#cc66e0]%d[/color]      Objetivos:" % [
		GameState.vp_player_1, GameState.vp_player_2
	]
	for tile in GameState.objective_tiles:
		if tile == null or not is_instance_valid(tile):
			continue
		var chip := ""
		var owner := ""
		if tile.objective_owner == 1:
			chip = "[color=#ff6b6b]●[/color]"
			owner = "[color=#ff6b6b]J1[/color]"
		elif tile.objective_owner == 2:
			chip = "[color=#cc66e0]●[/color]"
			owner = "[color=#cc66e0]J2[/color]"
		else:
			chip = "[color=#b8b8b8]○[/color]"
			owner = "[color=#b8b8b8]neutro[/color]"
		text += "   %s %s [%d VP] %s" % [chip, tile.tile_id, tile.objective_vp, owner]
	_objectives_label.text = text

## Pantalla de victoria: mas VP al final de la Fase 2 (empate -> ultimo en actuar).
func show_victory(winner: int, vp1: int, vp2: int) -> void:
	if _ui_root == null:
		return
	if _ui_root.get_node_or_null("VictoryPanel") != null:
		return
	var panel := PanelContainer.new()
	panel.name = "VictoryPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(480, 230)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "FIN DE LA PARTIDA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(title)
	var result := Label.new()
	result.text = "Gana el Jugador %d\nVP: %d - %d" % [winner, vp1, vp2]
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 20)
	vbox.add_child(result)
	var button := Button.new()
	button.text = "Volver al menu"
	button.custom_minimum_size = Vector2(220, 44)
	button.pressed.connect(func():
		_scene.get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	vbox.add_child(button)
	panel.add_child(vbox)
	_ui_root.add_child(panel)

# --- Timeline HUD (10 espacios con fichas por facción) ---

func _build_timeline_hud() -> void:
	if _timeline_built or _timeline_bar == null:
		return
	for i in range(TIMELINE_HUD_SPACES):
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(34, 42)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		var num := Label.new()
		num.name = "SpaceNum"
		num.text = str(i + 1)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 12)
		box.add_child(num)
		var chips := HBoxContainer.new()
		chips.name = "Chips"
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override("separation", 2)
		box.add_child(chips)
		_timeline_bar.add_child(box)
		_timeline_space_boxes.append(box)
	_timeline_built = true

func update_timeline_hud(active_unit = null) -> void:
	_build_timeline_hud()
	if _timeline_bar == null or _timeline_space_boxes.is_empty():
		return
	for i in range(TIMELINE_HUD_SPACES):
		var box = _timeline_space_boxes[i]
		var num = box.get_node("SpaceNum")
		var chips = box.get_node("Chips")
		# Limpiar fichas anteriores
		for child in chips.get_children():
			chips.remove_child(child)
		var space := i + 1
		# Color del número: amarillo si es el espacio activo de la Timeline global.
		if GameState.current_timeline_space == space:
			num.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		else:
			num.add_theme_color_override("font_color", Color(0.72, 0.78, 0.85))
		# Fichas de unidad en este espacio
		for u in GameState.units:
			if not is_instance_valid(u):
				continue
			if u.timeline_position != space:
				continue
			var chip := Label.new()
			chip.text = "A" if u.owner_player_id == 1 else "D"
			var col := Color(0.95, 0.35, 0.35) if u.owner_player_id == 1 else Color(0.80, 0.40, 0.85)
			if active_unit != null and u == active_unit:
				col = Color(1.0, 0.85, 0.2)
			chip.add_theme_color_override("font_color", col)
			chip.add_theme_font_size_override("font_size", 13)
			chips.add_child(chip)

func update_actions_hud(text: String) -> void:
	if _actions_label:
		_actions_label.text = text

func update_combat_log() -> void:
	if _combat_log_label == null:
		return
	var lines = GameState.game_log
	var start := maxi(0, lines.size() - 8)
	var txt := ""
	for i in range(start, lines.size()):
		txt += lines[i] + "\n"
	if txt == "":
		txt = "Combat log..."
	_combat_log_label.text = txt
