extends Resource
class_name GameState

## GameState — Persistent game state, saves, currency, progression

signal currency_changed(coins: int, gold: int)
signal car_unlocked(car_id: String)
signal upgrade_purchased(car_id: String, upgrade_type: String, level: int)
signal daily_reward_claimed(reward: Dictionary)

enum CurrencyType { COINS, GOLD }

## Singleton instance
static var instance: GameState = null

## Currency
@export var coins: int = 0
@export var gold: int = 0

## Progression
@export var owned_cars: Array[String] = ["sport"]
@export var current_car: String = "sport"
@export var selected_car: String = "sport"

## Upgrades per car: {car_id: {upgrade_type: level}}
var car_upgrades: Dictionary = {}

## Tuning settings per car
var car_tuning: Dictionary = {}

## Daily reward
var last_daily_reward_day: int = -1
var daily_streak: int = 0

## Lifetime stats
var total_distance: float = 0.0
var total_drift_score: int = 0
var total_playtime: float = 0.0
var races_completed: int = 0
var drifts_completed: int = 0
var best_drift_angle: float = 0.0
var longest_drift_distance: float = 0.0

## Settings
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var master_volume: float = 1.0
var graphics_quality: int = 2  # 0=Low, 1=Medium, 2=High, 3=Ultra
var control_scheme: int = 0  # 0=Tilt, 1=Touch, 2=Gamepad, 3=Steering Wheel
var camera_mode: int = 0  # 0=Chase, 1=Hood, 3=Dashboard

## Tutorial flags
var tutorial_completed: bool = false
var tutorial_step: int = 0

func _init() -> void:
	instance = self
	_load()

func _get_save_path() -> String:
	return "user://driftrush_save.json"

func _load() -> void:
	var file = FileAccess.open(_get_save_path(), FileAccess.READ)
	if file:
		var data = JSON.parse_string(file.get_as_text())
		if data:
			coins = data.get("coins", 0)
			gold = data.get("gold", 0)
			owned_cars = data.get("owned_cars", ["sport"])
			current_car = data.get("current_car", "sport")
			selected_car = data.get("selected_car", "sport")
			car_upgrades = data.get("car_upgrades", {})
			car_tuning = data.get("car_tuning", {})
			last_daily_reward_day = data.get("last_daily_reward_day", -1)
			daily_streak = data.get("daily_streak", 0)
			total_distance = data.get("total_distance", 0.0)
			total_drift_score = data.get("total_drift_score", 0)
			total_playtime = data.get("total_playtime", 0.0)
			races_completed = data.get("races_completed", 0)
			drifts_completed = data.get("drifts_completed", 0)
			best_drift_angle = data.get("best_drift_angle", 0.0)
			longest_drift_distance = data.get("longest_drift_distance", 0.0)
			music_volume = data.get("music_volume", 0.7)
			sfx_volume = data.get("sfx_volume", 0.8)
			master_volume = data.get("master_volume", 1.0)
			graphics_quality = data.get("graphics_quality", 2)
			control_scheme = data.get("control_scheme", 0)
			camera_mode = data.get("camera_mode", 0)
			tutorial_completed = data.get("tutorial_completed", false)
			tutorial_step = data.get("tutorial_step", 0)
			car_upgrades = data.get("car_upgrades", {})
			car_tuning = data.get("car_tuning", {})

func save() -> void:
	var data = {
		"coins": coins,
		"gold": gold,
		"owned_cars": owned_cars,
		"current_car": current_car,
		"selected_car": selected_car,
		"car_upgrades": car_upgrades,
		"car_tuning": car_tuning,
		"last_daily_reward_day": last_daily_reward_day,
		"daily_streak": daily_streak,
		"total_distance": total_distance,
		"total_drift_score": total_drift_score,
		"total_playtime": total_playtime,
		"races_completed": races_completed,
		"drifts_completed": drifts_completed,
		"best_drift_angle": best_drift_angle,
		"longest_drift_distance": longest_drift_distance,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"master_volume": master_volume,
		"graphics_quality": graphics_quality,
		"control_scheme": control_scheme,
		"camera_mode": camera_mode,
		"tutorial_completed": tutorial_completed,
		"tutorial_step": tutorial_step,
		"car_upgrades": car_upgrades,
		"car_tuning": car_tuning,
	}
	var file = FileAccess.open("user://driftrush_save.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()

func add_coins(amount: int) -> void:
	coins += amount
	currency_changed.emit(coins, gold)
	save()

func add_gold(amount: int) -> void:
	gold += amount
	currency_changed.emit(coins, gold)
	save()

func spend_coins(amount: int) -> bool:
	if coins >= amount:
		coins -= amount
		currency_changed.emit(coins, gold)
		save()
		return true
	return false

func spend_gold(amount: int) -> bool:
	if gold >= amount:
		gold -= amount
		currency_changed.emit(coins, gold)
		save()
		return true
	return false

func unlock_car(car_id: String) -> bool:
	if car_id in owned_cars:
		return false
	owned_cars.append(car_id)
	car_unlocked.emit(car_id)
	save()
	return true

func is_car_owned(car_id: String) -> bool:
	return car_id in owned_cars

func select_car(car_id: String) -> void:
	if car_id in owned_cars:
		selected_car = car_id
		save()

func get_upgrade_level(car_id: String, upgrade_type: String) -> int:
	if not car_upgrades.has(car_id):
		car_upgrades[car_id] = {}
	return car_upgrades[car_id].get(upgrade_type, 0)

func set_upgrade_level(car_id: String, upgrade_type: String, level: int) -> void:
	if not car_upgrades.has(car_id):
		car_upgrades[car_id] = {}
	car_upgrades[car_id][upgrade_type] = level
	upgrade_purchased.emit(car_id, upgrade_type, level)
	save()

func get_tuning(car_id: String, setting: String) -> float:
	if not car_tuning.has(car_id):
		car_tuning[car_id] = {}
	return car_tuning[car_id].get(setting, 0.5)

func set_tuning(car_id: String, setting: String, value: float) -> void:
	if not car_tuning.has(car_id):
		car_tuning[car_id] = {}
	car_tuning[car_id][setting] = clampf(value, 0.0, 1.0)
	save()

func can_claim_daily_reward() -> bool:
	var today = Time.get_unix_time_from_system() / 86400
	return last_daily_reward_day != int(today)

func claim_daily_reward() -> Dictionary:
	var today = int(Time.get_unix_time_from_system() / 86400)
	if last_daily_reward_day == int(Time.get_unix_time_from_system() / 86400):
		return {"success": false, "error": "Already claimed today"}

	last_daily_reward_day = int(Time.get_unix_time_from_system() / 86400)
	daily_streak += 1

	var base_coins = 500
	var streak_bonus = min(daily_streak * 50, 500)
	var bonus_gold = 0

	if daily_streak % 7 == 0:
		bonus_gold = 50
	elif daily_streak % 30 == 0:
		bonus_gold = 200

	var reward = {
		"coins": base_coins + streak_bonus,
		"gold": bonus_gold,
		"streak": daily_streak
	}

	add_coins(reward.coins)
	add_gold(reward.gold)
	daily_reward_claimed.emit(reward)
	save()
	return {"success": true, "reward": reward}

func get_upgrade_cost(car_id: String, upgrade_type: String, target_level: int) -> int:
	var base_cost = 0
	match upgrade_type:
		"engine": base_cost = 500
		"turbo": base_cost = 800
		"transmission": base_cost = 600
		"suspension": base_cost = 400
		"brakes": base_cost = 300
		"tires": base_cost = 250
		"weight_reduction": base_cost = 1000
		"aero": base_cost = 1500
		"nitrous": base_cost = 2000
		"body_kit": base_cost = 2000
		"ecu": base_cost = 1200
		"clutch": base_cost = 800
		"differential": base_cost = 1000
		"brakes": base_cost = 400
		"tires": base_cost = 350
		"suspension": base_cost = 500
		"body_kit": base_cost = 1500
		_:
			base_cost = 500

	var current_level = get_upgrade_level("global", upgrade_type)
	var level = target_level
	var cost = base_cost * pow(1.8, level - 1)
	return int(cost)

func can_afford_upgrade(car_id: String, upgrade_type: String) -> bool:
	var level = get_upgrade_level(car_id, upgrade_type) + 1
	var cost = get_upgrade_cost(car_id, upgrade_type, level)
	return coins >= cost

func purchase_upgrade(car_id: String, upgrade_type: String) -> bool:
	if not can_afford_upgrade(car_id, upgrade_type):
		return false
	var level = get_upgrade_level(car_id, upgrade_type) + 1
	var cost = get_upgrade_cost(car_id, upgrade_type, level)
	if spend_coins(get_upgrade_cost(car_id, upgrade_type, level)):
		set_upgrade_level(car_id, upgrade_type, level)
		return true
	return false

func get_car_stats(car_id: String) -> Dictionary:
	var preset = _get_car_preset(car_id)
	var stats = {
		"power": 0,
		"torque": 0,
		"weight": 0,
		"top_speed": 0,
		"acceleration": 0,
		"handling": 0,
		"braking": 0
	}
	
	if not preset:
		return stats
	
	var base_power = preset["engine_force"] / 10.0
	var base_weight = preset["mass"]
	var base_torque = preset["brake_force"]
	
	# Apply upgrades
	var engine_level = get_upgrade_level(car_id, "engine")
	var turbo_level = get_upgrade_level(car_id, "turbo")
	var weight_reduction = get_upgrade_level(car_id, "weight_reduction")
	var brake_level = get_upgrade_level(car_id, "brakes")
	var tire_level = get_upgrade_level(car_id, "tires")
	
	var power = base_power * (1.0 + engine_level * 0.15 + turbo_level * 0.25)
	var torque = base_torque * (1.0 + engine_level * 0.1 + turbo_level * 0.15)
	var weight = base_weight * (1.0 - weight_reduction * 0.05)
	var top_speed = 200 + engine_level * 15 + turbo_level * 20
	var accel = 8.0 - (engine_level * 0.3 + turbo_level * 0.4)
	
	stats.power = int(power)
	stats.torque = int(torque)
	stats.weight = int(weight)
	stats.top_speed = int(top_speed)
	stats.acceleration = round(accel * 10.0) / 10.0
	stats.handling = 50 + (get_upgrade_level(car_id, "suspension") * 5) + (get_upgrade_level(car_id, "tires") * 3)
	stats.braking = 50 + (get_upgrade_level(car_id, "brakes") * 5) + (get_upgrade_level(car_id, "tires") * 3)
	
	return stats

func _get_car_preset(car_id: String) -> Dictionary:
	var presets = {
		"sport": {
			"name": "Sport GT",
			"model_path": "res://Assets/Models/Vehicles/Sport Car_39.glb",
			"accent_color": Color(0.85, 0.12, 0.06, 1.0),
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
			"suspension_damping_compression": 0.3,
			"suspension_damping_relaxation": 0.5,
			"grip_curve": [Vector2(0.0, 1.0), Vector2(10.0, 1.0), Vector2(20.0, 0.85), Vector2(30.0, 0.65), Vector2(40.0, 0.45), Vector2(50.0, 0.3), Vector2(60.0, 0.2)],
		},
		"hatch": {
			"name": "Street Hatch",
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
			"suspension_damping_compression": 0.35,
			"suspension_damping_relaxation": 0.55,
			"grip_curve": [Vector2(0.0, 1.0), Vector2(10.0, 1.0), Vector2(20.0, 0.90), Vector2(30.0, 0.72), Vector2(40.0, 0.54), Vector2(50.0, 0.38), Vector2(60.0, 0.28)],
		},
		"police": {
			"name": "Interceptor",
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
			"suspension_damping_compression": 0.25,
			"suspension_damping_relaxation": 0.45,
			"grip_curve": [Vector2(0.0, 1.0), Vector2(10.0, 0.95), Vector2(20.0, 0.78), Vector2(30.0, 0.58), Vector2(40.0, 0.40), Vector2(50.0, 0.26), Vector2(60.0, 0.18)],
		},
	}
	return presets.get(car_id, presets["sport"])

func get_all_cars() -> Array[Dictionary]:
	var result = []
	for car_id in owned_cars:
		result.append(_get_car_preset(car_id))
	return result