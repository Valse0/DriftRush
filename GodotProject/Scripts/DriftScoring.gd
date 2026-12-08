extends Node
class_name DriftScoring

## DriftScoring — Drift state machine, skor hesaplama, combo lifecycle ve kalıcı best-score kaydı
## DriftScoringConfig resource kullanır

signal drift_started(angle: float, speed: float)
signal drift_updated(angle: float, speed: float, score_delta: int)
signal drift_ended(total_score: int, combo_count: int)
signal combo_changed(count: int)
signal score_changed(total: int)
signal best_score_changed(best: int)
signal best_lap_changed(best_lap: float)
signal drift_state_changed(state: int, angle: float, speed: float)

enum DriftState { IDLE, INITIATING, DRIFTING, RECOVERING }

const SAVE_PATH := "user://driftrush_save.cfg"

var _state: DriftState = DriftState.IDLE
var _current_score: int = 0
var _best_score: int = 0
var _best_lap_time: float = -1.0
var _combo_count: int = 0
var _drift_accumulator: float = 0.0
var _last_drift_time: float = 0.0
var _last_update_time: float = 0.0
var _drift_start_time: float = 0.0
var _max_angle_this_drift: float = 0.0
var _total_angle_this_drift: float = 0.0
var _drift_samples: int = 0

@export var config: Resource

func _ready() -> void:
	if not config:
		config = load("res://Resources/DriftScoringConfig.tres")
	if not config:
		config = _create_default_config()
	_load_save_data()

func _create_default_config() -> DriftScoringConfig:
	return DriftScoringConfig.new()

func _load_save_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		_best_score = int(cfg.get_value("records", "best_score", 0))
		_best_lap_time = float(cfg.get_value("records", "best_lap_time", -1.0))

func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_score", _best_score)
	cfg.set_value("records", "best_lap_time", _best_lap_time)
	cfg.save(SAVE_PATH)

func get_state() -> int:
	return int(_state)

func get_score() -> int:
	return _current_score

func get_pending_score() -> int:
	return int(_drift_accumulator)

func get_best_score() -> int:
	return _best_score

func get_best_lap_time() -> float:
	return _best_lap_time

func get_combo() -> int:
	return _combo_count

func get_combo_multiplier() -> float:
	if not config:
		return 1.0
	var mult: float = config.combo_multiplier_base + (_combo_count * config.combo_multiplier_increment)
	return minf(mult, config.max_combo_multiplier)

func record_lap_time(lap_sec: float) -> void:
	if lap_sec <= 0.0:
		return
	if _best_lap_time < 0.0 or lap_sec < _best_lap_time:
		_best_lap_time = lap_sec
		_save_data()
		best_lap_changed.emit(_best_lap_time)

func on_vehicle_slip_angle(angle: float, speed: float) -> void:
	if not config:
		return

	var abs_angle := absf(angle)
	var now := Time.get_ticks_msec() / 1000.0
	var dt := clampf(now - _last_update_time, 0.0, 0.1) if _last_update_time > 0.0 else (1.0 / 60.0)
	_last_update_time = now

	if _state == DriftState.IDLE and _combo_count > 0 and _last_drift_time > 0.0:
		if now - _last_drift_time > config.combo_window:
			_reset_combo()

	match _state:
		DriftState.IDLE:
			if _can_start_drift(abs_angle, speed):
				_transition_to_initiating(abs_angle, now)

		DriftState.INITIATING:
			if _can_sustain_drift(abs_angle, speed):
				_transition_to_drifting(abs_angle, speed, now)
			elif not _can_start_drift(abs_angle, speed):
				_transition_to_idle(now)

		DriftState.DRIFTING:
			if _can_sustain_drift(abs_angle, speed):
				_update_drift_scoring(abs_angle, speed, dt, now)
			else:
				_transition_to_recovering()

		DriftState.RECOVERING:
			if _can_sustain_drift(abs_angle, speed):
				_transition_to_drifting(abs_angle, speed, now)
			else:
				_transition_to_idle(now)

func _can_start_drift(angle: float, speed: float) -> bool:
	return angle >= config.min_drift_angle and speed >= config.min_speed_for_drift

func _can_sustain_drift(angle: float, speed: float) -> bool:
	return angle >= config.min_drift_angle and angle <= config.max_drift_angle and speed >= config.min_speed_for_drift * 0.5

func _transition_to_initiating(angle: float, now: float) -> void:
	_state = DriftState.INITIATING
	_drift_start_time = now
	_max_angle_this_drift = angle
	_total_angle_this_drift = angle
	_drift_samples = 1
	_drift_accumulator = 0.0
	drift_state_changed.emit(int(_state), angle, 0.0)

func _transition_to_drifting(angle: float, speed: float, now: float) -> void:
	if _state != DriftState.DRIFTING:
		_state = DriftState.DRIFTING
		drift_started.emit(angle, speed)
		_combo_count += 1
		combo_changed.emit(_combo_count)

	drift_state_changed.emit(int(_state), angle, speed)
	_max_angle_this_drift = maxf(_max_angle_this_drift, angle)
	_total_angle_this_drift += angle
	_drift_samples += 1
	_last_drift_time = now

func _transition_to_recovering() -> void:
	_state = DriftState.RECOVERING
	drift_state_changed.emit(int(_state), 0.0, 0.0)

func _transition_to_idle(now: float = 0.0) -> void:
	if _state == DriftState.DRIFTING or _state == DriftState.RECOVERING:
		_finalize_drift_score()
		if now > 0.0:
			_last_drift_time = now
		drift_ended.emit(_current_score, _combo_count)

	_state = DriftState.IDLE
	_max_angle_this_drift = 0.0
	_total_angle_this_drift = 0.0
	_drift_samples = 0
	drift_state_changed.emit(int(_state), 0.0, 0.0)

func _update_drift_scoring(angle: float, speed: float, dt: float, now: float) -> void:
	var angle_ratio := clampf(1.0 - absf(angle - 35.0) / 35.0, 0.0, 1.0)
	var angle_score: float = angle_ratio * config.angle_score_weight

	var speed_ratio := clampf(1.0 - absf(speed - config.ideal_speed) / config.ideal_speed, 0.0, 1.0)
	var speed_score: float = speed_ratio * config.speed_score_weight

	var duration_score: float = config.duration_score_weight * (1.0 / 60.0)
	var base_score := angle_score + speed_score + duration_score

	var multiplier := get_combo_multiplier()
	var frame_points := base_score * 100.0 * multiplier * (dt * 60.0)

	_drift_accumulator += frame_points
	_last_drift_time = now

	if _drift_accumulator >= 100.0:
		var points := int(_drift_accumulator)
		_current_score += points
		_drift_accumulator -= float(points)
		_update_best_score()
		score_changed.emit(_current_score)
		drift_updated.emit(angle, speed, points)

func _finalize_drift_score() -> int:
	if _drift_accumulator >= 1.0:
		var points := int(_drift_accumulator)
		_current_score += points
		_drift_accumulator = 0.0
		_update_best_score()
		score_changed.emit(_current_score)
	return _current_score

func _update_best_score() -> void:
	if _current_score > _best_score:
		_best_score = _current_score
		_save_data()
		best_score_changed.emit(_best_score)

func on_collision(major: bool) -> void:
	if major and config.collision_penalty_combo:
		_reset_combo()
		_drift_accumulator = 0.0
		_transition_to_idle()
	elif major:
		_transition_to_idle()

func on_track_exit() -> void:
	if config.track_exit_penalty_combo:
		_reset_combo()
		_drift_accumulator = 0.0
	_transition_to_idle()

func _reset_combo() -> void:
	if _combo_count > 0:
		_combo_count = 0
		combo_changed.emit(0)

func reset_all() -> void:
	_current_score = 0
	_combo_count = 0
	_drift_accumulator = 0.0
	_state = DriftState.IDLE
	_max_angle_this_drift = 0.0
	_total_angle_this_drift = 0.0
	_drift_samples = 0
	_last_drift_time = 0.0
	_last_update_time = 0.0
	_drift_start_time = 0.0
	score_changed.emit(0)
	combo_changed.emit(0)
	drift_state_changed.emit(int(_state), 0.0, 0.0)