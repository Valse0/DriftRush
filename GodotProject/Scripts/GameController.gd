extends Node
class_name GameController

## GameController — Oyun akışı: start, restart, mode selection
## M0: sadece restart flow stub'ı

signal game_started()
signal game_restarted()
signal mode_changed(mode: String)

enum GameMode { DRIFT_SCORE, TIME_TRIAL, FREE_DRIVE }

var _current_mode: GameMode = GameMode.DRIFT_SCORE
var _is_running: bool = false

func _ready() -> void:
	# InputManager'dan restart sinyalini dinle
	if InputManager.has_singleton("InputManager"):
		InputManager.get_singleton("InputManager").restart_requested.connect(_on_restart_requested)

func _on_restart_requested() -> void:
	request_restart()

func start_game(mode: GameMode = GameMode.DRIFT_SCORE) -> void:
	_current_mode = mode
	_is_running = true
	game_started.emit()
	mode_changed.emit(_get_mode_name(mode))

func request_restart() -> void:
	if _is_running:
		_is_running = false
		# DriftScoring reset
		if DriftScoring.has_singleton("DriftScoring"):
			DriftScoring.get_singleton("DriftScoring").reset_all()
		game_restarted.emit()
		# Kısa gecikmeyle yeniden başlat (scene reload için)
		await get_tree().create_timer(0.1).timeout
		_is_running = true
		game_started.emit()

func set_mode(mode: GameMode) -> void:
	_current_mode = mode
	mode_changed.emit(_get_mode_name(mode))

func get_mode() -> GameMode:
	return _current_mode

func is_running() -> bool:
	return _is_running

func _get_mode_name(mode: GameMode) -> String:
	match mode:
		GameMode.DRIFT_SCORE: return "Drift Score"
		GameMode.TIME_TRIAL: return "Time Trial"
		GameMode.FREE_DRIVE: return "Free Drive"
	return "Unknown"