extends Node
class_name InputManager

## InputManager — Mobile-first single-finger touch steering + desktop keyboard fallback
## Supports touch drag steering, A/D or Left/Right steer, W/Up throttle,
## S/Down brake/reverse, Space/button handbrake, G auto-gas toggle, H controls toggle, R restart.

signal steer_changed(value: float)  # -1.0 (sol) .. 1.0 (sağ)
signal throttle_changed(value: float)  # 0.0 .. 1.0
signal brake_changed(value: float)  # 0.0 .. 1.0
signal handbrake_changed(active: bool)
signal auto_throttle_changed(enabled: bool)
signal toggle_controls_requested()
signal restart_requested()

var _steer_value: float = 0.0
var _throttle_value: float = 1.0
var _brake_value: float = 0.0
var _is_touching: bool = false
var _touch_id: int = -1
var _auto_throttle: bool = true
var _space_handbrake: bool = false
var _touch_handbrake: bool = false
var _left_pressed: bool = false
var _right_pressed: bool = false
var _up_pressed: bool = false
var _down_pressed: bool = false

const DEAD_ZONE: float = 0.08
const SENSITIVITY: float = 1.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_handle_key(event)

func _handle_key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_A, KEY_LEFT:
			_left_pressed = event.pressed
			_update_keyboard_steer()
		KEY_D, KEY_RIGHT:
			_right_pressed = event.pressed
			_update_keyboard_steer()
		KEY_W, KEY_UP:
			_up_pressed = event.pressed
			_update_throttle_brake()
		KEY_S, KEY_DOWN:
			_down_pressed = event.pressed
			_update_throttle_brake()
		KEY_SPACE:
			if _space_handbrake != event.pressed:
				_space_handbrake = event.pressed
				_emit_handbrake()
		KEY_G:
			if event.pressed:
				set_auto_throttle(not _auto_throttle)
		KEY_H:
			if event.pressed:
				toggle_controls_requested.emit()
		KEY_R:
			if event.pressed:
				restart_requested.emit()

func _update_keyboard_steer() -> void:
	var target := 0.0
	if _left_pressed and not _right_pressed:
		target = -1.0
	elif _right_pressed and not _left_pressed:
		target = 1.0
	elif _is_touching:
		return
	if _steer_value != target:
		_steer_value = target
		steer_changed.emit(_steer_value)

func _update_throttle_brake() -> void:
	var next_brake := 1.0 if _down_pressed else 0.0
	var next_throttle := (0.0 if _down_pressed else 1.0) if _auto_throttle else (1.0 if _up_pressed else 0.0)
	if _brake_value != next_brake:
		_brake_value = next_brake
		brake_changed.emit(_brake_value)
	if _throttle_value != next_throttle:
		_throttle_value = next_throttle
		throttle_changed.emit(_throttle_value)

func _emit_handbrake() -> void:
	handbrake_changed.emit(_space_handbrake or _touch_handbrake)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if not _is_touching:
			_is_touching = true
			_touch_id = event.index
			_update_touch_steer(event.position.x)
	else:
		if event.index == _touch_id:
			_is_touching = false
			_touch_id = -1
			_steer_value = 0.0
			steer_changed.emit(_steer_value)

func _handle_drag(event: InputEventScreenDrag) -> void:
	if not _is_touching or event.index != _touch_id:
		return
	_update_touch_steer(event.position.x)

func _update_touch_steer(pos_x: float) -> void:
	var center_x := get_viewport().get_visible_rect().size.x * 0.5
	if center_x <= 0.0:
		return
	var rel_x := clampf((pos_x - center_x) / center_x, -1.0, 1.0)
	if absf(rel_x) < DEAD_ZONE:
		rel_x = 0.0
	_steer_value = rel_x * SENSITIVITY
	steer_changed.emit(_steer_value)

func set_auto_throttle(enabled: bool) -> void:
	if _auto_throttle == enabled:
		return
	_auto_throttle = enabled
	_update_throttle_brake()
	auto_throttle_changed.emit(_auto_throttle)

func get_auto_throttle() -> bool:
	return _auto_throttle

func set_touch_handbrake(active: bool) -> void:
	if _touch_handbrake == active:
		return
	_touch_handbrake = active
	_emit_handbrake()

func is_handbrake_active() -> bool:
	return _space_handbrake or _touch_handbrake

func get_steer_value() -> float:
	return _steer_value

func get_throttle_value() -> float:
	return _throttle_value

func get_brake_value() -> float:
	return _brake_value

func is_touching() -> bool:
	return _is_touching