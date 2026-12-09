extends Control
class_name MainMenu

## MainMenu — Ana menü, araba seçimi, garaj, günlük ödül, ayarlar

signal start_game_requested(mode: int)
signal open_garage_requested()
signal open_settings_requested()
signal open_daily_reward_requested()

@onready var _game_state = GameState.instance
@onready var _animation_player = $AnimationPlayer
@onready var _background_music = $BackgroundMusic

@onready var _btn_play = $Root/Buttons/BtnPlay
@onready var _btn_garage = $Root/Buttons/BtnGarage
@onready var _btn_settings = $Root/Buttons/BtnSettings
@onready var _btn_daily = $Root/Buttons/BtnDaily
@onready var _btn_shop = $Root/Buttons/BtnShop

@onready var _car_display = $CarDisplay
@onready var _car_name_label = $CarInfo/CarName
@onready var _car_stats_panel = $CarInfo/StatsPanel
@onready var _coins_label = $TopBar/CoinsLabel
@onready var _gold_label = $TopBar/GoldLabel

@onready var _carousel = $CarCarousel
@onready var _garage_panel = $GaragePanel
@onready var _settings_panel = $SettingsPanel
@onready var _daily_reward_panel = $DailyRewardPanel
@onready var _shop_panel = $ShopPanel

var _current_car_index: int = 0
var _owned_cars: Array[String] = []
var _animating_car: bool = false

func _ready() -> void:
	_owned_cars = GameState.instance.owned_cars
	_update_ui()
	_connect_signals()
	_play_intro_animation()
	_start_ambient_animation()
	
	# Auto-play background music
	if _background_music:
		_background_music.play()

func _connect_signals() -> void:
	_btn_play.pressed.connect(_on_play_pressed)
	_btn_garage.pressed.connect(_on_garage_pressed)
	_btn_settings.pressed.connect(_on_settings_pressed)
	_btn_daily.pressed.connect(_on_daily_pressed)
	_btn_shop.pressed.connect(_on_shop_pressed)
	
	if GameState.instance:
		GameState.instance.currency_changed.connect(_on_currency_changed)
		GameState.instance.car_unlocked.connect(_on_car_unlocked)

func _update_ui() -> void:
	_update_currency_display()
	_update_car_display()
	_update_daily_button()
	_update_carousel()

func _update_currency_display() -> void:
	if _coins_label:
		_coins_label.text = str(GameState.instance.coins)
	if _gold_label:
		_gold_label.text = str(GameState.instance.gold)

func _update_car_display() -> void:
	var car_id = GameState.instance.selected_car
	var preset = GameState.instance._get_car_preset(GameState.instance.selected_car)
	
	if _car_name_label:
		_car_name_label.text = preset.get("name", "Unknown")
	
	if _car_display and _car_display.get_child_count() > 0:
		# Car model already loaded by DriftController in game scene
		# Here we just show stats
		_update_car_stats_panel()
	
	# Update carousel selection
	_carousel.set_selected_index(_get_car_index(GameState.instance.selected_car))

func _update_car_stats_panel() -> void:
	var car_id = GameState.instance.selected_car
	var stats = GameState.instance.get_car_stats(car_id)
	
	if not _car_stats_panel:
		return
	
	# Clear existing stats
	for child in _car_stats_panel.get_children():
		child.queue_free()
	
	var stats_data = [
		["POWER", "%d HP" % stats.power, Color(0.9, 0.3, 0.2)],
		["TORQUE", "%d Nm" % stats.torque, Color(0.95, 0.7, 0.2)],
		["WEIGHT", "%d kg" % stats.weight, Color(0.6, 0.7, 0.8)],
		["TOP SPEED", "%d km/h" % stats.top_speed, Color(0.3, 0.8, 0.5)],
		["0-100", "%.1f s" % stats.acceleration, Color(0.9, 0.6, 0.2)],
		["HANDLING", "%d/100" % stats.handling, Color(0.3, 0.8, 0.6)],
		["BRAKING", "%d/100" % stats.braking, Color(0.8, 0.3, 0.3)],
	]
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 8)
	
	for stat in stats_data:
		var label = Label.new()
		label.text = stat[0]
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		add_child(label)
		
		var value = Label.new()
		value.text = stat[1]
		value.add_theme_font_size_override("font_size", 16)
		value.add_theme_color_override("font_color", stat[2])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(value)
	
	add_child(grid)

func _update_currency_display() -> void:
	if _coins_label:
		_coins_label.text = format_number(GameState.instance.coins)
	if _gold_label:
		_gold_label.text = str(GameState.instance.gold)

func _update_daily_button() -> void:
	var can_claim = GameState.instance.can_claim_daily_reward()
	if _btn_daily:
		_btn_daily.disabled = not can_claim
		if can_claim:
			_btn_daily.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			_btn_daily.add_theme_constant_override("pulse", 1)
		else:
			_btn_daily.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))

func _update_carousel() -> void:
	# Update carousel with owned cars
	# This would be implemented with a custom carousel control
	pass

func _get_car_index(car_id: String) -> int:
	return GameState.instance.owned_cars.find(car_id)

func _on_play_pressed() -> void:
	AudioServer.play_bus_sfx("click", load("res://Assets/Audio/UI/click.wav"))
	emit_signal("start_game_requested", GameState.instance.get_mode())

func _on_garage_pressed() -> void:
	AudioServer.play_bus_sfx("click", load("res://Assets/Audio/UI/click.wav"))
	_open_garage()

func _on_settings_pressed() -> void:
	AudioServer.play_bus_sfx("click", load("res://Assets/Audio/UI/click.wav"))
	_open_settings()

func _on_daily_pressed() -> void:
	AudioServer.play_bus_sfx("click", load("res://Assets/Audio/UI/click.wav"))
	_open_daily_reward()

func _on_shop_pressed() -> void:
	AudioServer.play_bus_sfx("click", load("res://Assets/Audio/UI/click.wav"))
	_open_shop()

func _on_currency_changed(coins: int, gold: int) -> void:
	_update_currency_display()

func _on_car_unlocked(car_id: String) -> void:
	_owned_cars = GameState.instance.owned_cars
	_update_carousel()
	_show_unlock_animation()

func _play_intro_animation() -> void:
	if _animation_player:
		_animation_player.play("intro")

func _start_ambient_animation() -> void:
	# Subtle camera sway, particle effects, etc.
	pass

func _open_garage() -> void:
	if _garage_panel:
		_garage_panel.visible = true
		_garage_panel.popup_centered()

func _open_settings() -> void:
	if _settings_panel:
		_settings_panel.visible = true
		_settings_panel.popup_centered()

func _open_daily_reward() -> void:
	if _daily_reward_panel:
		_daily_reward_panel.visible = true
		_daily_reward_panel.popup_centered()

func _open_shop() -> void:
	if _shop_panel:
		_shop_panel.visible = true
		_shop_panel.popup_centered()

func _show_unlock_animation() -> void:
	# Play car unlock animation
	pass

func _on_currency_changed(coins: int, gold: int) -> void:
	_update_currency_display()

func _on_car_unlocked(car_id: String) -> void:
	_owned_cars = GameState.instance.owned_cars
	# Refresh carousel
	pass