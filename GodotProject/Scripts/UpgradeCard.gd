extends PanelContainer
class_name UpgradeCard

## UpgradeCard — Tek bir upgrade kartı: seviye, maliyet, açıklama, buton

signal upgrade_requested(upgrade_type: String)

@onready var _icon = $Content/Icon
@onready var _title = $Content/Info/Title
@onready var _description = $Content/Info/Description
@onready var _level_label = $Content/Info/LevelRow/LevelLabel
@onready var _progress_bar = $Content/Info/LevelRow/ProgressBar
@onready var _cost_label = $Content/Info/CostRow/CostLabel
@onready var _btn_upgrade = $Content/BtnUpgrade

var _upgrade_type: String = ""
var _car_id: String = ""
var _current_level: int = 0
var _max_level: int = 5

@export var upgrade_type: String = "":
	set(value):
		_upgrade_type = value
		_update_display()

var _upgrade_type: String = ""
var _car_id: String = ""
var _current_level: int = 0
var _max_level: int = 5

func _ready() -> void:
	_btn_upgrade.pressed.connect(_on_upgrade_pressed)

func setup(car_id: String, upgrade_type: String, current_level: int, max_level: int = 5) -> void:
	_car_id = car_id
	_upgrade_type = upgrade_type
	_current_level = current_level
	_max_level = max_level
	
	_upgrade_type = upgrade_type
	_update_display()
	_update_button_state()

func _update_display() -> void:
	var upgrade_info = _get_upgrade_info(_upgrade_type)
	
	if _title:
		_title.text = upgrade_info.name
	if _description:
		_description.text = upgrade_info.description
	
	var level_text = "LEVEL %d/%d" % [_current_level, _max_level]
	if _current_level >= _max_level:
		_level_label.text = "MAX LEVEL"
	else:
		_level_label.text = "LEVEL %d/%d" % [_current_level, _max_level]
	
	if _progress_bar:
		_progress_bar.max_value = _max_level
		_progress_bar.value = _current_level
	
	if _cost_label:
		if _current_level >= _max_level:
			_cost_label.text = "MAX LEVEL"
		else:
			var cost = GameState.instance.get_upgrade_cost("", _upgrade_type, _current_level + 1)
			_cost_label.text = format_number(cost)

func _update_button_state() -> void:
	if _current_level >= _max_level:
		if _btn_upgrade:
			_btn_upgrade.text = "MAX LEVEL"
			_btn_upgrade.disabled = true
			_btn_upgrade.remove_theme_color_override("font_color")
			_btn_upgrade.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	else:
		if _btn_upgrade:
			_btn_upgrade.text = "UPGRADE"
			_btn_upgrade.disabled = false
			_btn_upgrade.remove_theme_color_override("font_color")

func _get_upgrade_info(upgrade_type: String) -> Dictionary:
	var info = {
		"engine": {
			"name": "ENGINE",
			"description": "Increases engine power output and torque",
			"icon": "engine"
		},
		"turbo": {
			"name": "TURBO",
			"description": "Adds forced induction for massive power gains",
			"icon": "turbo"
		},
		"transmission": {
			"name": "TRANSMISSION",
			"description": "Faster shifts, closer ratios, launch control",
			"icon": "settings"
		},
		"suspension": {
			"name": "SUSPENSION",
			"description": "Adjustable coilovers, anti-roll bars, alignment",
			"icon": "build"
		},
		"brakes": {
			"name": "BRAKES",
			"description": "Larger rotors, multi-piston calipers, race pads",
			"icon": "disc"
		},
		"tires": {
			"name": "TIRES",
			"description": "Semi-slick compound, wider contact patch",
			"icon": "tire"
		},
		"weight_reduction": {
			"name": "WEIGHT REDUCTION",
			"description": "Carbon fiber parts, stripped interior, polycarbonate",
			"icon": "remove"
		},
		"aero": {
			"name": "AERO PACKAGE",
			"description": "Front splitter, rear wing, diffuser, canards",
			"icon": "airflow"
		},
		"nitrous": {
			"name": "NITROUS OXIDE",
			"description": "Instant power boost, purge system, bottle heater",
			"icon": "local_fire_department"
		},
		"body_kit": {
			"name": "WIDE BODY KIT",
			"description": "Fender flares, side skirts, front lip, rear diffuser",
			"icon": "crop_free"
		},
		"ecu": {
			"name": "ECU TUNE",
			"description": "Custom mapping, launch control, anti-lag, flat shift",
			"icon": "memory"
		},
		"clutch": {
			"name": "RACING CLUTCH",
			"description": "Ceramic discs, lightweight flywheel, quicker engagement",
			"icon": "build_circle"
		},
		"differential": {
			"name": "LSD",
			"description": "Limited-slip diff, adjustable lock, torque vectoring",
			"icon": "settings"
		},
		"brakes": {
			"name": "CARBON BRAKES",
			"description": "Carbon-ceramic rotors, 6-piston calipers, fade resistance",
			"icon": "disc"
		},
		"tires": {
			"name": "SEMI-SLICKS",
			"description": "DOT-approved, soft compound, heated blankets",
			"icon": "circle"
		},
		"suspension": {
			"name": "COILOVERS",
			"description": "Adjustable height, damping, camber, caster, toe",
			"icon": "tune"
		},
		"body_kit": {
			"name": "WIDE BODY",
			"description": "Fender flares, vented hood, carbon doors",
			"icon": "crop_free"
		}
	}
	return info.get(_upgrade_type, {"name": _upgrade_type.to_upper(), "description": "Performance upgrade", "icon": "build"})

func _on_upgrade_pressed() -> void:
	emit_signal("upgrade_requested", _upgrade_type)