extends Node
class_name InputManager

## InputManager — Tek parmak dokunmatik steering abstraction
## Mobil-first: TouchScreenButton yerine InputEventScreenTouch + gesture detection
## Desktop test için keyboard fallback (A/D veya Left/Right)

signal steer_changed(value: float)  # -1.0 (sol) .. 1.0 (sağ)
signal restart_requested()
signal handbrake_changed(active: bool)

var _steer_value: float = 0.0
var _is_touching: bool = false
var _touch_id: int = -1
var _screen_center_x: float = 0.0
var _handbrake_active: bool = false

const DEAD_ZONE: float = 0.08
const SENSITIVITY: float = 1.0

func _ready() -> void:
	_screen_center_x = get_viewport().get_visible_rect().size.x * 0.5

func _input(event: InputEvent) -> void:
	# Touch input
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	
	# Keyboard fallback (desktop testing)
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_A, KEY_LEFT:
				_steer_value = -1.0
				steer_changed.emit(_steer_value)
			KEY_D, KEY_RIGHT:
				_steer_value = 1.0
				steer_changed.emit(_steer_value)
			KEY_R:
				restart_requested.emit()
			KEY_SPACE:
				_handbrake_active = true
				handbrake_changed.emit(true)
	
	# Keyboard release
	if event is InputEventKey and not event.pressed:
		match event.keycode:
			KEY_A, KEY_LEFT:
				if _steer_value < 0.0:
					_steer_value = 0.0
					steer_changed.emit(_steer_value)
			KEY_D, KEY_RIGHT:
				if _steer_value > 0.0:
					_steer_value = 0.0
					steer_changed.emit(_steer_value)
			KEY_SPACE:
				_handbrake_active = false
				handbrake_changed.emit(false)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if not _is_touching:
			_is_touching = true
			_touch_id = event.index
	else:
		if event.index == _touch_id:
			_is_touching = false
			_touch_id = -1
			_steer_value = 0.0
			steer_changed.emit(_steer_value)

func _handle_drag(event: InputEventScreenDrag) -> void:
	if not _is_touching or event.index != _touch_id:
		return
	
	var rel_x: float = (event.position.x - _screen_center_x) / _screen_center_x
	rel_x = clamp(rel_x, -1.0, 1.0)
	
	if abs(rel_x) < DEAD_ZONE:
		rel_x = 0.0
	
	_steer_value = rel_x * SENSITIVITY
	steer_changed.emit(_steer_value)

func get_steer_value() -> float:
	return _steer_value

func is_touching() -> bool:
	return _is_touching