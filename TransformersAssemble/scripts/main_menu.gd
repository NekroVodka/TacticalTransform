extends Control

## Main menu controller.
## Handles navigation between panels and applies the active faction theme.

@onready var background: ColorRect = %Background
@onready var background_accent: ColorRect = %BackgroundAccent
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var faction_label: Label = %FactionLabel
@onready var version_label: Label = %VersionLabel

@onready var main_panel: PanelContainer = %MainPanel
@onready var play_panel: PanelContainer = %PlayPanel
@onready var options_panel: PanelContainer = %OptionsPanel

@onready var play_button: Button = %PlayButton
@onready var options_button: Button = %OptionsButton
@onready var quit_button: Button = %QuitButton

@onready var campaign_button: Button = %CampaignButton
@onready var vs_ai_button: Button = %VsAIButton
@onready var online_button: Button = %OnlineButton
@onready var play_back_button: Button = %PlayBackButton

@onready var autobots_button: Button = %AutobotsButton
@onready var decepticons_button: Button = %DecepticonsButton

# Options controls
@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var master_value_label: Label = %MasterValueLabel
@onready var music_value_label: Label = %MusicValueLabel
@onready var sfx_value_label: Label = %SFXValueLabel
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var vsync_check: CheckBox = %VSyncCheck
@onready var resolution_option: OptionButton = %ResolutionOption
@onready var options_back_button: Button = %OptionsBackButton

@onready var status_label: Label = %StatusLabel

func _ready() -> void:
	_setup_resolution_options()
	_load_settings_to_ui()
	_connect_signals()
	_show_main_panel()
	_apply_theme()
	_update_faction_label()
	status_label.text = ""

func _setup_resolution_options() -> void:
	resolution_option.clear()
	for res in GameSettings.RESOLUTIONS:
		resolution_option.add_item("%d x %d" % [res.x, res.y])
	resolution_option.select(GameSettings.resolution_index)

func _load_settings_to_ui() -> void:
	master_slider.value = GameSettings.master_volume
	music_slider.value = GameSettings.music_volume
	sfx_slider.value = GameSettings.sfx_volume
	fullscreen_check.button_pressed = GameSettings.fullscreen
	vsync_check.button_pressed = GameSettings.vsync
	resolution_option.select(GameSettings.resolution_index)
	_update_volume_labels()

func _connect_signals() -> void:
	play_button.pressed.connect(_on_play_pressed)
	options_button.pressed.connect(_on_options_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	campaign_button.pressed.connect(_on_campaign_pressed)
	vs_ai_button.pressed.connect(_on_vs_ai_pressed)
	online_button.pressed.connect(_on_online_pressed)
	play_back_button.pressed.connect(_show_main_panel)

	autobots_button.pressed.connect(_on_autobots_pressed)
	decepticons_button.pressed.connect(_on_decepticons_pressed)

	master_slider.value_changed.connect(_on_master_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vsync_check.toggled.connect(_on_vsync_toggled)
	resolution_option.item_selected.connect(_on_resolution_selected)
	options_back_button.pressed.connect(_show_main_panel)

	GameSettings.faction_changed.connect(_on_faction_changed)

func _show_main_panel() -> void:
	main_panel.visible = true
	play_panel.visible = false
	options_panel.visible = false
	status_label.text = ""

func _show_play_panel() -> void:
	main_panel.visible = false
	play_panel.visible = true
	options_panel.visible = false
	status_label.text = ""

func _show_options_panel() -> void:
	main_panel.visible = false
	play_panel.visible = false
	options_panel.visible = true
	status_label.text = ""

func _on_play_pressed() -> void:
	_show_play_panel()

func _on_options_pressed() -> void:
	_show_options_panel()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_campaign_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/battle/battle_scene.tscn")

func _on_vs_ai_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/battle/battle_scene.tscn")

func _on_online_pressed() -> void:
	status_label.text = "Online battle is coming soon."

func _on_autobots_pressed() -> void:
	GameSettings.set_faction(GameSettings.Faction.AUTOBOTS)

func _on_decepticons_pressed() -> void:
	GameSettings.set_faction(GameSettings.Faction.DECEPTICONS)

func _on_faction_changed(_faction_name: String) -> void:
	_apply_theme()
	_update_faction_label()

func _update_faction_label() -> void:
	faction_label.text = "Faction: %s" % GameSettings.get_faction_name()

func _on_master_volume_changed(value: float) -> void:
	GameSettings.set_master_volume(value)
	_update_volume_labels()

func _on_music_volume_changed(value: float) -> void:
	GameSettings.set_music_volume(value)
	_update_volume_labels()

func _on_sfx_volume_changed(value: float) -> void:
	GameSettings.set_sfx_volume(value)
	_update_volume_labels()

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	GameSettings.set_fullscreen(toggled_on)

func _on_vsync_toggled(toggled_on: bool) -> void:
	GameSettings.set_vsync(toggled_on)

func _on_resolution_selected(index: int) -> void:
	GameSettings.set_resolution(index)

func _update_volume_labels() -> void:
	master_value_label.text = "%d%%" % int(GameSettings.master_volume * 100)
	music_value_label.text = "%d%%" % int(GameSettings.music_volume * 100)
	sfx_value_label.text = "%d%%" % int(GameSettings.sfx_volume * 100)

func _apply_theme() -> void:
	var colors: Dictionary = GameSettings.get_theme_colors()

	# Background
	background.color = colors["background_top"]
	background_accent.color = colors["background_bottom"]

	# Title & labels
	title_label.add_theme_color_override("font_color", colors["text"])
	subtitle_label.add_theme_color_override("font_color", colors["accent"])
	faction_label.add_theme_color_override("font_color", colors["text_muted"])
	version_label.add_theme_color_override("font_color", colors["text_muted"])
	status_label.add_theme_color_override("font_color", colors["accent"])

	# Panels
	_style_panel(main_panel, colors)
	_style_panel(play_panel, colors)
	_style_panel(options_panel, colors)

	# Buttons
	var primary_buttons: Array[Button] = [play_button, options_button, campaign_button, vs_ai_button, online_button]
	for btn in primary_buttons:
		_style_button(btn, colors["primary"], colors["primary_hover"], colors["text"])

	var secondary_buttons: Array[Button] = [quit_button, play_back_button, options_back_button]
	for btn in secondary_buttons:
		_style_button(btn, colors["secondary"], colors["secondary_hover"], colors["text"])

	# Faction selector buttons (highlight active)
	_style_faction_buttons(colors)

	# Option labels
	_style_option_labels(colors)
	_style_check_box(fullscreen_check, colors)
	_style_check_box(vsync_check, colors)
	_style_option_button(resolution_option, colors)
	_style_slider(master_slider, colors)
	_style_slider(music_slider, colors)
	_style_slider(sfx_slider, colors)

func _style_panel(panel: PanelContainer, colors: Dictionary) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colors["panel"]
	style.border_color = colors["accent"]
	style.set_border_width_all(2)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.set_content_margin_all(20)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", style)

func _style_button(button: Button, normal_color: Color, hover_color: Color, text_color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = normal_color
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.set_content_margin_all(10)

	var hover := normal.duplicate()
	hover.bg_color = hover_color

	var pressed := normal.duplicate()
	pressed.bg_color = hover_color.darkened(0.15)

	var disabled := normal.duplicate()
	disabled.bg_color = normal_color.darkened(0.4)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)

func _style_faction_buttons(colors: Dictionary) -> void:
	var autobot_active := GameSettings.is_autobots()
	# Autobots button: blue/red accent when active
	var autobot_color := Color("#1565C0") if autobot_active else Color("#3A3F4A")
	var autobot_hover := Color("#1E88E5") if autobot_active else Color("#4A5568")
	_style_button(autobots_button, autobot_color, autobot_hover, colors["text"])
	
	# Decepticons button: purple when active
	var decepticon_color := Color("#6A1B9A") if not autobot_active else Color("#3A3F4A")
	var decepticon_hover := Color("#8E24AA") if not autobot_active else Color("#4A5568")
	_style_button(decepticons_button, decepticon_color, decepticon_hover, colors["text"])

	# Add a subtle border to indicate selection
	_set_button_border(autobots_button, autobot_active, Color("#4FC3F7"))
	_set_button_border(decepticons_button, not autobot_active, Color("#B388FF"))

func _set_button_border(button: Button, active: bool, border_color: Color) -> void:
	var normal: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
	var hover: StyleBoxFlat = button.get_theme_stylebox("hover").duplicate()
	var pressed: StyleBoxFlat = button.get_theme_stylebox("pressed").duplicate()
	var focus: StyleBoxFlat = button.get_theme_stylebox("focus").duplicate()
	var width := 2 if active else 1
	var color := border_color if active else Color("#555555")
	for style in [normal, hover, pressed, focus]:
		style.border_color = color
		style.set_border_width_all(width)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)

func _style_option_labels(colors: Dictionary) -> void:
	var labels := [
		%AudioHeader, %VideoHeader,
		%MasterLabel, %MusicLabel, %SFXLabel,
		%ResolutionLabel
	]
	for label in labels:
		(label as Label).add_theme_color_override("font_color", colors["text"])
	
	for value_label in [master_value_label, music_value_label, sfx_value_label]:
		value_label.add_theme_color_override("font_color", colors["text_muted"])

func _style_check_box(check: CheckBox, colors: Dictionary) -> void:
	check.add_theme_color_override("font_color", colors["text"])
	check.add_theme_color_override("font_hover_color", colors["accent"])
	check.add_theme_color_override("font_pressed_color", colors["accent"])
	check.add_theme_color_override("font_focus_color", colors["accent"])

func _style_option_button(option: OptionButton, colors: Dictionary) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = colors["panel_light"]
	normal.border_color = colors["accent"]
	normal.set_border_width_all(1)
	normal.corner_radius_top_left = 4
	normal.corner_radius_top_right = 4
	normal.corner_radius_bottom_left = 4
	normal.corner_radius_bottom_right = 4
	normal.set_content_margin_all(6)
	option.add_theme_stylebox_override("normal", normal)
	option.add_theme_stylebox_override("hover", normal)
	option.add_theme_stylebox_override("pressed", normal)
	option.add_theme_stylebox_override("focus", normal)
	option.add_theme_color_override("font_color", colors["text"])
	option.add_theme_color_override("font_hover_color", colors["text"])
	option.add_theme_color_override("font_pressed_color", colors["text"])

func _style_slider(slider: HSlider, colors: Dictionary) -> void:
	var grabber_area := StyleBoxFlat.new()
	grabber_area.bg_color = colors["primary"]
	grabber_area.corner_radius_top_left = 3
	grabber_area.corner_radius_top_right = 3
	grabber_area.corner_radius_bottom_left = 3
	grabber_area.corner_radius_bottom_right = 3
	grabber_area.content_margin_top = 4
	grabber_area.content_margin_bottom = 4
	
	var grabber_area_highlight := grabber_area.duplicate()
	grabber_area_highlight.bg_color = colors["primary_hover"]
	
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color("#3A3A44")
	slider_bg.corner_radius_top_left = 3
	slider_bg.corner_radius_top_right = 3
	slider_bg.corner_radius_bottom_left = 3
	slider_bg.corner_radius_bottom_right = 3
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	
	slider.add_theme_stylebox_override("slider", slider_bg)
	slider.add_theme_stylebox_override("grabber_area", grabber_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber_area_highlight)
