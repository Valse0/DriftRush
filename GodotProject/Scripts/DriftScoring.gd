extends Node
class_name DriftScoring

## DriftScoring — Drift state machine, skor hesaplama ve combo lifecycle
## M1'de DriftController'dan event alacak, M2'de scoring formülleri implement edilecek

signal drift_started(angle: float, speed: float)
signal drift_updated(angle: float, speed: float, score_delta: int)
signal drift_ended(total_score: int, combo_count: int)
signal combo_changed(count: int)
signal score_changed(total: int)

enum DriftState { IDLE, INITIATING, DRIFTING, RECOVERING }

var _state: DriftState = DriftState.IDLE
var _current_score: int = 0
var _combo_count: int = 0
var _drift_accumulator: float = 0.0

# Tuning values (sonra Resources'a taşınacak)
const MIN_DRIFT_ANGLE: float = 15.0  # derece
const MAX_DRIFT_ANGLE: float = 60.0
const MIN_SPEED_FOR_DRIFT: float = 8.0  # m/s
const IDEAL_SPEED: float = 20.0
const COMBO_WINDOW: float = 2.0  # saniye

func _ready() -> void:
	pass

func get_state() -> DriftState:
	return _state

func get_score() -> int:
	return _current_score

func get_combo() -> int:
	return _combo_count

## DriftController'dan çağrılacak eventler (M1 sonrası)
func on_vehicle_slip_angle(angle: float, speed: float) -> void:
	# M2'de implement edilecek: state machine + scoring
	pass

func on_collision(major: bool) -> void:
	if major:
		_reset_combo()
		_state = DriftState.IDLE

func on_track_exit() -> void:
	_reset_combo()
	_state = DriftState.IDLE

func _reset_combo() -> void:
	if _combo_count > 0:
		_combo_count = 0
		combo_changed.emit(0)

func reset_all() -> void:
	_current_score = 0
	_combo_count = 0
	_drift_accumulator = 0.0
	_state = DriftState.IDLE
	score_changed.emit(0)
	combo_changed.emit(0)