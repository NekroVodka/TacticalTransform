extends Node3D
class_name TacticalCamera

## Tactical camera (XCOM-like): elevated, angled, pan/zoom/rotate/focus.
## Supports keyboard pan/rotate/zoom and mouse drag orbit (RMB) + pan (MMB).

@export var move_speed: float = 18.0
@export var fast_move_multiplier: float = 1.8
@export var zoom_speed: float = 2.0
@export var min_zoom: float = 8.0
@export var max_zoom: float = 45.0
@export var rotation_speed: float = 1.8
@export var mouse_rotate_sensitivity: float = 0.01
@export var mouse_pan_sensitivity: float = 0.03
@export var min_pitch_degrees: float = -75.0
@export var max_pitch_degrees: float = -25.0

@onready var camera: Camera3D = $Camera3D

var _zoom_distance: float = 24.0
var _target_position: Vector3 = Vector3.ZERO
var _target_rotation_y: float = deg_to_rad(-35.0)
var _target_pitch: float = deg_to_rad(-50.0)

var _rotating := false
var _panning := false

func _ready() -> void:
	_target_position = global_position
	_apply_camera_transform(true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_distance = clampf(_zoom_distance - zoom_speed, min_zoom, max_zoom)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_distance = clampf(_zoom_distance + zoom_speed, min_zoom, max_zoom)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_rotating = mb.pressed
			if mb.pressed:
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = mb.pressed
			if mb.pressed:
				get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _rotating:
			_target_rotation_y -= motion.relative.x * mouse_rotate_sensitivity
			_target_pitch -= motion.relative.y * mouse_rotate_sensitivity
			_target_pitch = clampf(_target_pitch, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
			get_viewport().set_input_as_handled()
		elif _panning:
			_pan_by_screen_delta(motion.relative)
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_handle_keyboard_input(delta)
	_apply_camera_transform(false, delta)

func _handle_keyboard_input(delta: float) -> void:
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1

	var speed := move_speed
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= fast_move_multiplier

	if input_dir != Vector3.ZERO:
		input_dir = input_dir.normalized()
		# Move relative to camera yaw
		var yaw_basis := Basis(Vector3.UP, _target_rotation_y)
		_target_position += (yaw_basis * input_dir) * speed * delta

	# Rotation
	if Input.is_key_pressed(KEY_Q):
		_target_rotation_y += rotation_speed * delta
	if Input.is_key_pressed(KEY_E):
		_target_rotation_y -= rotation_speed * delta

	# Zoom keys
	if Input.is_key_pressed(KEY_R):
		_zoom_distance = clampf(_zoom_distance - zoom_speed * delta * 10.0, min_zoom, max_zoom)
	if Input.is_key_pressed(KEY_F):
		_zoom_distance = clampf(_zoom_distance + zoom_speed * delta * 10.0, min_zoom, max_zoom)

func _pan_by_screen_delta(delta_pixels: Vector2) -> void:
	# Pan on the board plane relative to current camera yaw.
	var yaw_basis := Basis(Vector3.UP, _target_rotation_y)
	var right := yaw_basis * Vector3.RIGHT
	var forward := yaw_basis * Vector3.FORWARD
	# Invert X so dragging right moves board right (camera left)
	var pan := (-right * delta_pixels.x + forward * delta_pixels.y) * mouse_pan_sensitivity * (_zoom_distance / 24.0)
	pan.y = 0.0
	_target_position += pan

func _apply_camera_transform(immediate: bool, delta: float = 0.0) -> void:
	if immediate:
		global_position = _target_position
		rotation = Vector3(0.0, _target_rotation_y, 0.0)
	else:
		global_position = global_position.lerp(_target_position, clampf(delta * 10.0, 0.0, 1.0))
		var new_yaw := lerp_angle(rotation.y, _target_rotation_y, clampf(delta * 10.0, 0.0, 1.0))
		rotation = Vector3(0.0, new_yaw, 0.0)

	# Orbit camera around pivot (this node) by yaw+pitch and distance.
	var yaw := _target_rotation_y
	var pitch := _target_pitch
	var cp := cos(pitch)
	var sp := sin(pitch)
	var cy := cos(yaw)
	var sy := sin(yaw)
	# Offset behind pivot based on yaw/pitch
	var offset := Vector3(sy * cp, -sp, cy * cp) * _zoom_distance
	camera.global_position = global_position + offset
	camera.look_at(global_position, Vector3.UP)

func focus_on(world_position: Vector3, instant: bool = false) -> void:
	_target_position = Vector3(world_position.x, 0.0, world_position.z)
	if instant:
		global_position = _target_position

func set_zoom(distance: float) -> void:
	_zoom_distance = clampf(distance, min_zoom, max_zoom)

func rotate_camera_yaw(delta_radians: float) -> void:
	_target_rotation_y += delta_radians

func set_camera_angles(yaw_radians: float, pitch_radians: float) -> void:
	_target_rotation_y = yaw_radians
	_target_pitch = clampf(pitch_radians, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
