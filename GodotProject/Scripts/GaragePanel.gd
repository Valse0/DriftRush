extends AcceptDialog
class_name GaragePanel

## GaragePanel — Araba seçimi, upgrade sistemi, tuning, araba önizleme

signal car_selected(car_id: String)
signal upgrade_purchased(car_id: String, upgrade_type: String, level: int)
signal tuning_changed(car_id: String, setting: String, value: float)
signal car_purchased(car_id: String)

@onready var _game_state = GameState.instance
@onready var _car_preview = $Panel/Content/LeftPanel/CarPreview/CarViewport/World3D/CarVisual
@onready var _car_name_label = $Panel/Content/RightPanel/CarInfo/CarName
@onready var _car_tagline = $Panel/Content/RightPanel/CarInfo/CarTagline
@onready var _upgrades_container = $Panel/Content/LeftPanel/UpgradesPanel/UpgradesContainer
@onready var _upgrades_scroll = $Panel/Content/RightPanel/UpgradesScroll
@onready var _upgrades_list = $Panel/Content/RightPanel/UpgradesScroll/UpgradesList
@onready var _car_name_label = $Panel/Content/RightPanel/CarInfo/CarName
@onready var _car_tagline = $Panel/Content/RightPanel/CarInfo/CarTagline
@onready var _stats_labels = {
	"power": $Panel/Content/RightPanel/CarInfo/StatsGrid/PowerStat,
	"torque": $Panel/Content/RightPanel/CarInfo/StatsGrid/TorqueStat,
	"weight": $Panel/Content/RightPanel/CarInfo/StatsGrid/WeightStat,
	"top_speed": $Panel/Content/RightPanel/CarInfo/StatsGrid/TopSpeedStat,
	"0-100": $Panel/Content/RightPanel/CarInfo/StatsGrid/ZeroToHundredStat,
	"handling": $Panel/Content/RightPanel/CarInfo/StatsGrid/HandlingStat,
	"braking": $Panel/Content/RightPanel/CarInfo/StatsGrid/BrakingStat,
}
@onready var _upgrades_container = $Panel/Content/LeftPanel/UpgradesPanel/UpgradesContainer
@onready var _car_name_label = $Panel/Content/RightPanel/CarInfo/CarName
@onready var _car_tagline = $Panel/Content/RightPanel/CarInfo/CarTagline
@onready var _coins_label = $Panel/BottomBar/CoinsDisplay/CoinsLabel
@onready var _gold_label = $Panel/BottomBar/GoldLabel
@onready var _btn_prev_car = $Panel/TitleBar/CarSelector/BtnPrevCar
@onready var _btn_next_car = $Panel/TitleBar/CarSelector/BtnNextCar
@onready var _btn_select = $Panel/BottomBar/BtnSelect
@onready var _btn_close = $Panel/TitleBar/BtnClose
@onready var _coins_label = $Panel/BottomBar/CoinsDisplay/CoinsLabel
@onready var _gold_label = $Panel/BottomBar/GoldLabel
@onready var _btn_select_car = $Panel/BottomBar/BtnSelect
@onready var _coins_label_bottom = $Panel/BottomBar/CoinsDisplay/CoinsLabel
@onready var _gold_label_bottom = $Panel/BottomBar/GoldLabel

var _owned_cars: Array[String] = []
var _current_car_index: int = 0
var _car_preview_scene: PackedScene = preload("res://Scenes/UI/CarPreview.tscn")
var _upgrade_card_scene: PackedScene = preload("res://Scenes/UI/UpgradeCard.tscn")

func _ready() -> void:
	_owned_cars = GameState.instance.owned_cars
	_current_car_index = _owned_cars.find(GameState.instance.selected_car)
	
	_btn_prev_car.pressed.connect(_on_prev_car_pressed)
	_btn_next_car.pressed.connect(_on_next_car_pressed)
	_btn_select.pressed.connect(_on_select_pressed)
	_btn_close.pressed.connect(_on_close_pressed)
	
	if GameState.instance:
		GameState.instance.currency_changed.connect(_on_currency_changed)
		GameState.instance.car_unlocked.connect(_on_car_unlocked)
	
	_update_ui()
	_load_car_preview()

func _update_ui() -> void:
	_update_currency_display()
	_update_car_display()
	_update_upgrades_list()
	_update_select_button()

func _update_currency_display() -> void:
	if _coins_label:
		_coins_label.text = format_number(GameState.instance.coins)
	if _gold_label:
		_gold_label.text = str(GameState.instance.gold)

func _update_car_display() -> void:
	var car_id = GameState.instance.selected_car
	var preset = GameState.instance._get_car_preset(car_id)
	var stats = GameState.instance.get_car_stats(car_id)
	
	if _car_name_label:
		_car_name_label.text = preset.get("name", "Unknown")
	if _car_tagline:
		_car_tagline.text = preset.get("tagline", "")
	
	# Update stats
	if _stats_labels.has("power"):
		_stats_labels["power"].text = "POWER: %d HP" % stats.power
	if _stats_labels.has("torque"):
		_stats_labels["torque"].text = "TORQUE: %d Nm" % stats.torque
	if _stats_labels.has("weight"):
		_stats_labels["weight"].text = "WEIGHT: %d kg" % stats.weight
	if _stats_labels.has("top_speed"):
		_stats_labels["top_speed"].text = "TOP SPEED: %d km/h" % stats.top_speed
	if _stats_labels.has("0-100"):
		_stats_labels["0-100"].text = "0-100: %.1f s" % stats.acceleration
	if _stats_labels.has("handling"):
		_stats_labels["handling"].text = "HANDLING: %d/100" % stats.handling
	if _stats_labels.has("braking"):
		_stats_labels["braking"].text = "BRAKING: %d/100" % stats.braking

func _update_select_button() -> void:
	var car_id = GameState.instance.selected_car
	var is_owned = GameState.instance.is_car_owned(car_id)
	
	if _btn_select:
		if is_owned:
			if GameState.instance.current_car == GameState.instance.selected_car:
				_btn_select.text = "SELECTED"
				_btn_select.disabled = true
				_btn_select.remove_theme_color_override("font_color")
				_btn_select.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
			else:
				_btn_select.text = "SELECT"
				_btn_select.disabled = false
				_btn_select.remove_theme_color_override("font_color")
		else:
			var cost = _get_car_cost()
			_btn_select.text = "BUY: %d" % cost
			_btn_select.disabled = not GameState.instance.can_afford_car(cost)
			
	func _get_car_cost() -> int:
		var car_id = GameState.instance.selected_car
		match car_id:
			"hatch": return 15000
			"police": return 25000
			_: return 0

func _update_currency_display() -> void:
	if GameState.instance:
		if _coins_label:
			_coins_label.text = format_number(GameState.instance.coins)
		if _gold_label:
			_gold_label.text = str(GameState.instance.gold)

func _load_car_preview() -> void:
	# Clear existing car model
	for child in _car_preview.get_children():
		child.queue_free()
	
	var car_id = GameState.instance.selected_car
	var preset = GameState.instance._get_car_preset(GameState.instance.selected_car)
	var model_path = preset.get("model_path", "res://Assets/Models/Vehicles/Sport Car_39.glb")
	var y_offset = float(preset.get("model_y_offset", -0.389))
	
	var car_scene = load(model_path) as PackedScene
	if car_scene:
		var car_instance = car_scene.instantiate() as Node3D
		if car_instance:
			car_instance.name = "VehicleVisualModel"
			_car_preview.add_child(car_instance)
			car_instance.rotation.y = 0
			car_instance.position = Vector3(0.0, y_offset, 0.0)
			_fix_materials(car_instance)
		else:
			push_error("Could not load car model: %s" % model_path)

func _fix_materials(node: Node3D) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			if child.mesh:
				for i in range(child.mesh.get_surface_count()):
					var mat: Material = child.mesh.surface_get_material(i)
					if mat:
						if mat is StandardMaterial3D:
							mat.albedo_color = Color(1, 1, 1, 1)
							mat.use_vertex_colors = false
		_fix_materials(child)

func _on_prev_car_pressed() -> void:
	_current_car_index = (_current_car_index - 1) % _owned_cars.size()
	GameState.instance.selected_car = _owned_cars[_current_car_index]
	_update_ui()
	_load_car_preview()

func _on_next_car_pressed() -> void:
	_current_car_index = (_current_car_index + 1) % _owned_cars.size()
	GameState.instance.selected_car = _owned_cars[_current_car_index]
	_update_ui()
	_load_car_preview()

func _on_select_pressed() -> void:
	var car_id = GameState.instance.selected_car
	if GameState.instance.is_car_owned(car_id):
		GameState.instance.current_car = car_id
		GameState.instance.save()
		accept()
	else:
		var cost = _get_car_cost()
		if GameState.instance.spend_coins(_get_car_cost()):
			GameState.instance.unlock_car(GameState.instance.selected_car)
			GameState.instance.current_car = GameState.instance.selected_car
			GameState.instance.save()
			accept()
			_show_purchase_feedback()

func _get_car_cost() -> int:
	var car_id = GameState.instance.selected_car
	match car_id:
		"hatch": return 15000
		"police": return 25000
		_: return 0

func _show_purchase_feedback() -> void:
	# Show purchase confirmation
	pass

func _on_close_pressed() -> void:
	cancel()

func _on_currency_changed(coins: int, gold: int) -> void:
	_update_currency_display()

func _on_car_unlocked(car_id: String) -> void:
	_owned_cars = GameState.instance.owned_cars
	_update_ui()

func format_number(num: int) -> String:
	var str = str(num)
	var result = ""
	for i in range(str.length()):
		if i > 0 and (str.length() - i) % 3 == 0:
			result += ","
		result += str[i]
	return result