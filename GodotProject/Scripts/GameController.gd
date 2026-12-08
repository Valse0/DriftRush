extends Node
class_name GameController

## GameController — Oyun akışı, mod seçimi ve 3 araç preset yönetimi

signal game_started()
signal game_restarted()
signal mode_changed(mode: int)
signal vehicle_changed(preset_id: String)

enum GameMode { DRIFT_SCORE, TIME_TRIAL, FREE_DRIVE }

const VEHICLE_PRESETS: Array[Dictionary] = [
	{
		"id": "sport",
		"name": "Sport GT",
		"tagline": "Balanced Drift Spec",
		"model_path": "res://Assets/Models/Vehicles/Sport Car_39.glb",
		"accent_color": Color(0.94, 0.27, 0.27, 1.0),
		"model_y_offset": -0.389,
		"mass": 1200.0,
		"engine_force": 4500.0,
		"brake_force": 6000.0,
		"max_speed": 60.0,
		"drag_coefficient": 0.32,
		"downforce_coefficient": 0.15,
		"drift_initiation_angle": 12.0,
		"drift_sustain_min_angle": 15.0,
		"drift_sustain_max_angle": 55.0,
		"drift_recovery_rate": 3.5,
		"front_grip_multiplier": 1.0,
		"rear_grip_multiplier": 0.85,
		"steering_lock": 40.0,
		"steering_speed": 180.0,
		"suspension_travel": 0.15,
		"suspension_stiffness": 35.0,
		"grip_curve": [
			Vector2(0.0, 1.0),
			Vector2(10.0, 1.0),
			Vector2(20.0, 0.85),
			Vector2(30.0, 0.65),
			Vector2(40.0, 0.45),
			Vector2(50.0, 0.30),
			Vector2(60.0, 0.20),
		],
	},
	{
		"id": "hatch",
		"name": "Street Hatch",
		"tagline": "Nimble Grip & Quick Snap",
		"model_path": "res://Assets/Models/Vehicles/Hatchback Car_15.glb",
		"accent_color": Color(0.22, 0.74, 0.97, 1.0),
		"model_y_offset": -0.45,
		"mass": 1050.0,
		"engine_force": 4100.0,
		"brake_force": 5800.0,
		"max_speed": 54.0,
		"drag_coefficient": 0.34,
		"downforce_coefficient": 0.18,
		"drift_initiation_angle": 11.0,
		"drift_sustain_min_angle": 14.0,
		"drift_sustain_max_angle": 52.0,
		"drift_recovery_rate": 4.2,
		"front_grip_multiplier": 1.08,
		"rear_grip_multiplier": 0.90,
		"steering_lock": 44.0,
		"steering_speed": 210.0,
		"suspension_travel": 0.14,
		"suspension_stiffness": 38.0,
		"grip_curve": [
			Vector2(0.0, 1.0),
			Vector2(10.0, 1.0),
			Vector2(20.0, 0.90),
			Vector2(30.0, 0.72),
			Vector2(40.0, 0.54),
			Vector2(50.0, 0.38),
			Vector2(60.0, 0.28),
		],
	},
	{
		"id": "police",
		"name": "Interceptor",
		"tagline": "Heavy Torque & Wide Slides",
		"model_path": "res://Assets/Models/Vehicles/Police Car N_4.glb",
		"accent_color": Color(0.96, 0.62, 0.04, 1.0),
		"model_y_offset": -0.45,
		"mass": 1420.0,
		"engine_force": 5200.0,
		"brake_force": 6400.0,
		"max_speed": 65.0,
		"drag_coefficient": 0.30,
		"downforce_coefficient": 0.13,
		"drift_initiation_angle": 10.0,
		"drift_sustain_min_angle": 15.0,
		"drift_sustain_max_angle": 60.0,
		"drift_recovery_rate": 3.0,
		"front_grip_multiplier": 0.98,
		"rear_grip_multiplier": 0.78,
		"steering_lock": 38.0,
		"steering_speed": 165.0,
		"suspension_travel": 0.16,
		"suspension_stiffness": 32.0,
		"grip_curve": [
			Vector2(0.0, 1.0),
			Vector2(10.0, 0.95),
			Vector2(20.0, 0.78),
			Vector2(30.0, 0.58),
			Vector2(40.0, 0.40),
			Vector2(50.0, 0.26),
			Vector2(60.0, 0.18),
		],
	},
]

var _current_mode: GameMode = GameMode.DRIFT_SCORE
var _current_vehicle_id: String = "sport"
var _is_running: bool = false

func _ready() -> void:
	var im := get_node_or_null("/root/InputManager")
	if im and not im.restart_requested.is_connected(_on_restart_requested):
		im.restart_requested.connect(_on_restart_requested)
	start_game(_current_mode)

func _on_restart_requested() -> void:
	request_restart()

func start_game(mode: GameMode = GameMode.DRIFT_SCORE) -> void:
	_current_mode = mode
	_is_running = true
	game_started.emit()
	mode_changed.emit(int(mode))

func request_restart() -> void:
	_is_running = false
	var ds := get_node_or_null("/root/DriftScoring")
	if ds:
		ds.reset_all()
	game_restarted.emit()
	await get_tree().create_timer(0.1).timeout
	_is_running = true
	game_started.emit()

func set_mode(mode: GameMode) -> void:
	if _current_mode == mode:
		return
	_current_mode = mode
	mode_changed.emit(int(mode))
	request_restart()

func get_mode() -> GameMode:
	return _current_mode

func get_mode_name(mode: GameMode) -> String:
	match mode:
		GameMode.DRIFT_SCORE:
			return "Drift Score"
		GameMode.TIME_TRIAL:
			return "Time Trial"
		GameMode.FREE_DRIVE:
			return "Free Drive"
	return "Unknown"

func select_vehicle(preset_id: String) -> void:
	if preset_id == _current_vehicle_id:
		return
	for p in VEHICLE_PRESETS:
		if p["id"] == preset_id:
			_current_vehicle_id = preset_id
			vehicle_changed.emit(_current_vehicle_id)
			request_restart()
			return

func get_vehicle_id() -> String:
	return _current_vehicle_id

func get_vehicle_presets() -> Array[Dictionary]:
	return VEHICLE_PRESETS

func get_vehicle_preset(preset_id: String = "") -> Dictionary:
	var target_id := preset_id if preset_id != "" else _current_vehicle_id
	for p in VEHICLE_PRESETS:
		if p["id"] == target_id:
			return p
	return VEHICLE_PRESETS[0]

func create_handling_for_preset(preset_id: String = "") -> VehicleHandling:
	var p := get_vehicle_preset(preset_id)
	var h := VehicleHandling.new()
	h.mass = p["mass"]
	h.engine_force = p["engine_force"]
	h.brake_force = p["brake_force"]
	h.max_speed = p["max_speed"]
	h.drag_coefficient = p["drag_coefficient"]
	h.downforce_coefficient = p["downforce_coefficient"]
	h.drift_initiation_angle = p["drift_initiation_angle"]
	h.drift_sustain_min_angle = p["drift_sustain_min_angle"]
	h.drift_sustain_max_angle = p["drift_sustain_max_angle"]
	h.drift_recovery_rate = p["drift_recovery_rate"]
	h.front_grip_multiplier = p["front_grip_multiplier"]
	h.rear_grip_multiplier = p["rear_grip_multiplier"]
	h.steering_lock = p["steering_lock"]
	h.steering_speed = p["steering_speed"]
	h.suspension_travel = p["suspension_travel"]
	h.suspension_stiffness = p["suspension_stiffness"]

	var curve := Curve.new()
	curve.max_value = 1.0
	curve.max_domain = 60.0
	for pt in p["grip_curve"]:
		curve.add_point(pt)
	h.grip_curve = curve
	return h

func is_running() -> bool:
	return _is_running