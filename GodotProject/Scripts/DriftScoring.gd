extends Node
class_name DriftScoring

## DriftScoring — Drift state machine, skor hesaplama ve combo lifecycle
## DriftScoringConfig resource kullanır

signal drift_started(angle: float, speed: float)
signal drift_updated(angle: float, speed: float, score_delta: int)
signal drift_ended(total_score: int, combo_count: int)
signal combo_changed(count: int)
signal score_changed(total: int)
signal drift_state_changed(state: int, angle: float, speed: float)

enum DriftState { IDLE, INITIATING, DRIFTING, RECOVERING }

var _state: DriftState = DriftState.IDLE
var _current_score: int = 0
var _combo_count: int = 0
var _drift_accumulator: float = 0.0
var _last_drift_time: float = 0.0
var _drift_start_time: float = 0.0
var _max_angle_this_drift: float = 0.0
var _total_angle_this_drift: float = 0.0
var _drift_samples: int = 0

@export var config: Resource

func _ready() -> void:
	if not config:
		config = load("res://Resources/DriftScoringConfig.tres")
	
	# Default config oluştur
	if not config:
		config = _create_default_config()

func _create_default_config() -> Resource:
	var cfg = Resource.new()
	cfg.min_drift_angle = 15.0
	cfg.max_drift_angle = 60.0
	cfg.min_speed_for_drift = 8.0
	cfg.ideal_speed = 20.0
	cfg.speed_score_weight = 0.4
	cfg.angle_score_weight = 0.4
	cfg.duration_score_weight = 0.2
	cfg.combo_window = 2.0
	cfg.combo_multiplier_base = 1.0
	cfg.combo_multiplier_increment = 0.25
	cfg.max_combo_multiplier = 3.0
	cfg.line_quality_enabled = true
	cfg.line_quality_weight = 0.15
	cfg.track_boundary_penalty = 0.5
	cfg.spin_penalty_score = 0
	cfg.collision_penalty_combo = true
	cfg.track_exit_penalty_combo = true
	return cfg

func get_state() -> int:
	return int(_state)

func get_score() -> int:
	return _current_score

func get_combo() -> int:
	return _combo_count

func get_combo_multiplier() -> float:
	var mult = config.combo_multiplier_base + (_combo_count * config.combo_multiplier_increment)
	return min(mult, config.max_combo_multiplier)

## DriftController'dan her frame çağrılır
func on_vehicle_slip_angle(angle: float, speed: float) -> void:
	if not config:
		return
	
	var abs_angle = abs(angle)
	var now = Time.get_ticks_msec() / 1000.0
	
	match _state:
		DriftState.IDLE:
			if _can_start_drift(abs_angle, speed):
				_transition_to_initiating(abs_angle, speed, now)
		
		DriftState.INITIATING:
			if _can_sustain_drift(abs_angle, speed):
				_transition_to_drifting(abs_angle, speed, now)
			elif not _can_start_drift(abs_angle, speed):
				_transition_to_idle()
		
		DriftState.DRIFTING:
			if _can_sustain_drift(abs_angle, speed):
				_update_drift_scoring(abs_angle, speed, now)
			else:
				_transition_to_recovering(now)
		
		DriftState.RECOVERING:
			if _can_sustain_drift(abs_angle, speed):
				_transition_to_drifting(abs_angle, speed, now)
			else:
				_transition_to_idle()

func _can_start_drift(angle: float, speed: float) -> bool:
	return angle >= config.min_drift_angle and speed >= config.min_speed_for_drift

func _can_sustain_drift(angle: float, speed: float) -> bool:
	return angle >= config.min_drift_angle and angle <= config.max_drift_angle and speed >= config.min_speed_for_drift * 0.5

func _transition_to_initiating(angle: float, speed: float, now: float) -> void:
	_state = DriftState.INITIATING
	_drift_start_time = now
	_max_angle_this_drift = angle
	_total_angle_this_drift = angle
	_drift_samples = 1
	_drift_accumulator = 0.0

func _transition_to_drifting(angle: float, speed: float, now: float) -> void:
	if _state != DriftState.DRIFTING:
		_state = DriftState.DRIFTING
		drift_started.emit(angle, speed)
		_combo_count += 1
		combo_changed.emit(_combo_count)
		drift_state_changed.emit(int(_state), angle, speed)
	
	# Update drift stats
	_max_angle_this_drift = max(_max_angle_this_drift, angle)
	_total_angle_this_drift += angle
	_drift_samples += 1
	_last_drift_time = now

func _transition_to_recovering(now: float) -> void:
	_state = DriftState.RECOVERING
	drift_state_changed.emit(int(_state), 0.0, 0.0)

func _transition_to_idle() -> void:
	if _state == DriftState.DRIFTING or _state == DriftState.RECOVERING:
		# Drift bitti - final skor hesapla
		var final_score = _finalize_drift_score()
		drift_ended.emit(_current_score, _combo_count)
	
	_state = DriftState.IDLE
	_max_angle_this_drift = 0.0
	_total_angle_this_drift = 0.0
	_drift_samples = 0
	drift_state_changed.emit(int(_state), 0.0, 0.0)

func _update_drift_scoring(angle: float, speed: float, now: float) -> void:
	# Angle score: ideal angle'e yakın olunca max puan
	var angle_ratio = 1.0 - abs(angle - 35.0) / 35.0  # 35 derece ideal
	angle_ratio = clamp(angle_ratio, 0.0, 1.0)
	var angle_score = angle_ratio * config.angle_score_weight
	
	# Speed score: ideal speed'e yakın olunca max puan
	var speed_ratio = 1.0 - abs(speed - config.ideal_speed) / config.ideal_speed
	speed_ratio = clamp(speed_ratio, 0.0, 1.0)
	var speed_score = speed_ratio * config.speed_score_weight
	
	# Duration score: her frame küçük bir puan
	var duration_score = config.duration_score_weight * (1.0 / 60.0)  # per frame at 60fps
	
	# Base score per frame
	var base_score = angle_score + speed_score + duration_score
	
	# Combo multiplier
	var multiplier = get_combo_multiplier()
	var frame_score = int(base_score * 100 * multiplier)
	
	_drift_accumulator += frame_score
	
	# Her 100 puanda bir score_changed emit et
	if _drift_accumulator >= 100:
		var points = int(_drift_accumulator)
		_current_score += points
		_drift_accumulator -= points
		score_changed.emit(_current_score)
		drift_updated.emit(angle, speed, points)

func _finalize_drift_score() -> int:
	# Kalan accumulator'ı ekle
	if _drift_accumulator >= 1.0:
		var points = int(_drift_accumulator)
		_current_score += points
		_drift_accumulator = 0.0
		score_changed.emit(_current_score)
	
	return _current_score

func on_collision(major: bool) -> void:
	if major and config.collision_penalty_combo:
		_reset_combo()
		_transition_to_idle()
	elif major:
		# Sadece drift'i bitir, combo koru
		_transition_to_idle()

func on_track_exit() -> void:
	if config.track_exit_penalty_combo:
		_reset_combo()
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
	_drift_start_time = 0.0
	score_changed.emit(0)
	combo_changed.emit(0)
	drift_state_changed.emit(int(_state), 0.0, 0.0)