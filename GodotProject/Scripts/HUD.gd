extends CanvasLayer
class_name HUD

## HUD — Telemetry overlay, combo/drift state banners, barrier alert,
## mode & 3-car selector, touch Drift/Brake, Auto-Gas toggle, and collapsible control dock.

var _speed_value_label: Label
var _score_title_label: Label
var _score_value_label: Label
var _pending_label: Label
var _lap_card: VBoxContainer
var _lap_title_label: Label
var _lap_value_label: Label

var _combo_panel: PanelContainer
var _combo_label: Label
var _multiplier_label: Label
var _drift_state_panel: PanelContainer
var _drift_state_label: Label
var _crash_panel: PanelContainer

var _toggle_dock_btn: Button
var _dock_panel: PanelContainer
var _mode_buttons: Dictionary = {}
var _car_buttons: Dictionary = {}
var _handbrake_btn: Button
var _auto_gas_btn: Button
var _slip_footer_label: Label

var _dock_collapsed: bool = false

# Pause menu
var _pause_overlay: PanelContainer
var _pause_btn: Button
var _is_paused: bool = false
var _crash_flash_timer: float = 0.0

var _drift_scoring: Node
var _game_controller: Node
var _input_manager: Node
var _drift_controller: Node

func _ready() -> void:
	_drift_scoring = get_node_or_null("/root/DriftScoring")
	_game_controller = get_node_or_null("/root/GameController")
	_input_manager = get_node_or_null("/root/InputManager")

	_build_ui()

	if _drift_scoring:
		if not _drift_scoring.score_changed.is_connected(_on_score_changed):
			_drift_scoring.score_changed.connect(_on_score_changed)
		if not _drift_scoring.combo_changed.is_connected(_on_combo_changed):
			_drift_scoring.combo_changed.connect(_on_combo_changed)
		if not _drift_scoring.drift_state_changed.is_connected(_on_drift_state_changed):
			_drift_scoring.drift_state_changed.connect(_on_drift_state_changed)
		if _drift_scoring.has_signal("best_score_changed"):
			_drift_scoring.best_score_changed.connect(_on_best_score_changed)

	if _game_controller:
		if not _game_controller.mode_changed.is_connected(_on_mode_changed):
			_game_controller.mode_changed.connect(_on_mode_changed)
		if _game_controller.has_signal("vehicle_changed"):
			_game_controller.vehicle_changed.connect(_on_vehicle_changed)
		if _game_controller.has_signal("game_restarted"):
			_game_controller.game_restarted.connect(_on_game_restarted)

	if _input_manager:
		if _input_manager.has_signal("auto_throttle_changed"):
			_input_manager.auto_throttle_changed.connect(_on_auto_throttle_changed)
		if _input_manager.has_signal("handbrake_changed"):
			_input_manager.handbrake_changed.connect(_on_handbrake_changed)
		if _input_manager.has_signal("toggle_controls_requested"):
			_input_manager.toggle_controls_requested.connect(_on_toggle_dock_pressed)

	call_deferred("_find_drift_controller")
	_refresh_dock_states()

func _find_drift_controller() -> void:
	var controllers := get_tree().get_nodes_in_group("player")
	if controllers.size() > 0:
		_drift_controller = controllers[0]
		if _drift_controller.has_signal("crashed") and not _drift_controller.crashed.is_connected(_on_player_crashed):
			_drift_controller.crashed.connect(_on_player_crashed)

func _make_card_style(bg: Color, border: Color, radius: int = 10, pad_x: int = 14, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

func _style_button(btn: Button, bg: Color, border: Color, fg: Color, radius: int = 6) -> void:
	var normal := _make_card_style(bg, border, radius, 10, 6)
	var hover := _make_card_style(bg.lightened(0.08), border.lightened(0.15), radius, 10, 6)
	var pressed := _make_card_style(bg.darkened(0.12), border, radius, 10, 6)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 13)

func _build_ui() -> void:
	var root := MarginContainer.new()
	root.name = "RootOverlay"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("margin_left", 16)
	root.add_theme_constant_override("margin_right", 16)
	root.add_theme_constant_override("margin_top", 16)
	root.add_theme_constant_override("margin_bottom", 14)
	add_child(root)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(outer_vbox)

	# --- TOP-LEFT TELEMETRY & BANNERS ---
	var top_section := VBoxContainer.new()
	top_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_section.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_section.add_theme_constant_override("separation", 8)
	outer_vbox.add_child(top_section)

	var telemetry_panel := PanelContainer.new()
	telemetry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telemetry_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.03, 0.05, 0.10, 0.88), Color(0.24, 0.30, 0.42, 0.85), 12, 16, 10)
	)
	top_section.add_child(telemetry_panel)

	var telemetry_row := HBoxContainer.new()
	telemetry_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telemetry_row.add_theme_constant_override("separation", 20)
	telemetry_panel.add_child(telemetry_row)

	# Speed column
	var speed_col := VBoxContainer.new()
	speed_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var speed_title := Label.new()
	speed_title.text = "SPEED"
	speed_title.add_theme_font_size_override("font_size", 11)
	speed_title.add_theme_color_override("font_color", Color(0.58, 0.65, 0.75))
	speed_col.add_child(speed_title)
	_speed_value_label = Label.new()
	_speed_value_label.text = "0 km/h"
	_speed_value_label.add_theme_font_size_override("font_size", 22)
	_speed_value_label.add_theme_color_override("font_color", Color.WHITE)
	speed_col.add_child(_speed_value_label)
	telemetry_row.add_child(speed_col)

	# Score column
	var score_col := VBoxContainer.new()
	score_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_title_label = Label.new()
	_score_title_label.text = "SCORE"
	_score_title_label.add_theme_font_size_override("font_size", 11)
	_score_title_label.add_theme_color_override("font_color", Color(0.58, 0.65, 0.75))
	score_col.add_child(_score_title_label)

	var score_val_row := HBoxContainer.new()
	score_val_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_val_row.add_theme_constant_override("separation", 8)
	_score_value_label = Label.new()
	_score_value_label.text = "0"
	_score_value_label.add_theme_font_size_override("font_size", 22)
	_score_value_label.add_theme_color_override("font_color", Color(0.99, 0.88, 0.28))
	score_val_row.add_child(_score_value_label)

	_pending_label = Label.new()
	_pending_label.visible = false
	_pending_label.text = "+0"
	_pending_label.add_theme_font_size_override("font_size", 14)
	_pending_label.add_theme_color_override("font_color", Color(0.30, 0.90, 0.55))
	score_val_row.add_child(_pending_label)
	score_col.add_child(score_val_row)
	telemetry_row.add_child(score_col)

	# Lap column
	_lap_card = VBoxContainer.new()
	_lap_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lap_card.visible = false
	_lap_title_label = Label.new()
	_lap_title_label.text = "LAP 1"
	_lap_title_label.add_theme_font_size_override("font_size", 11)
	_lap_title_label.add_theme_color_override("font_color", Color(0.58, 0.65, 0.75))
	_lap_card.add_child(_lap_title_label)
	_lap_value_label = Label.new()
	_lap_value_label.text = "0:00.00"
	_lap_value_label.add_theme_font_size_override("font_size", 22)
	_lap_value_label.add_theme_color_override("font_color", Color(0.43, 0.91, 0.69))
	_lap_card.add_child(_lap_value_label)
	telemetry_row.add_child(_lap_card)

	# Pause button
	_pause_btn = Button.new()
	_pause_btn.text = "⏸"
	_pause_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button(_pause_btn, Color(0.12, 0.16, 0.24), Color(0.25, 0.31, 0.42), Color(0.9, 0.94, 0.98), 8)
	_pause_btn.add_theme_constant_override("icon_margin", 4)
	_pause_btn.add_theme_font_size_override("font_size", 20)
	_pause_btn.pressed.connect(_on_pause_pressed)
	telemetry_row.add_child(_pause_btn)

	# Banners Row
	var banner_row := HBoxContainer.new()
	banner_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_row.add_theme_constant_override("separation", 8)
	top_section.add_child(banner_row)

	_combo_panel = PanelContainer.new()
	_combo_panel.visible = false
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.03, 0.06, 0.12, 0.9), Color(0.16, 0.75, 0.50, 0.75), 8, 12, 6)
	)
	var combo_hbox := HBoxContainer.new()
	combo_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_hbox.add_theme_constant_override("separation", 8)
	_combo_label = Label.new()
	_combo_label.add_theme_font_size_override("font_size", 15)
	_combo_label.add_theme_color_override("font_color", Color(0.45, 0.94, 0.68))
	combo_hbox.add_child(_combo_label)
	_multiplier_label = Label.new()
	_multiplier_label.visible = false
	_multiplier_label.add_theme_font_size_override("font_size", 13)
	_multiplier_label.add_theme_color_override("font_color", Color(0.99, 0.78, 0.25))
	combo_hbox.add_child(_multiplier_label)
	_combo_panel.add_child(combo_hbox)
	banner_row.add_child(_combo_panel)

	_drift_state_panel = PanelContainer.new()
	_drift_state_panel.visible = false
	_drift_state_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drift_state_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.24, 0.10, 0.03, 0.88), Color(0.98, 0.50, 0.16, 0.7), 8, 12, 6)
	)
	_drift_state_label = Label.new()
	_drift_state_label.add_theme_font_size_override("font_size", 15)
	_drift_state_label.add_theme_color_override("font_color", Color(1.0, 0.64, 0.28))
	_drift_state_panel.add_child(_drift_state_label)
	banner_row.add_child(_drift_state_panel)

	_crash_panel = PanelContainer.new()
	_crash_panel.visible = false
	_crash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crash_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.32, 0.06, 0.06, 0.92), Color(0.95, 0.28, 0.28, 0.8), 8, 12, 6)
	)
	var crash_lbl := Label.new()
	crash_lbl.text = "BARRIER IMPACT — COMBO RESET"
	crash_lbl.add_theme_font_size_override("font_size", 13)
	crash_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.84))
	_crash_panel.add_child(crash_lbl)
	banner_row.add_child(_crash_panel)

	# --- Pause Overlay (hidden by default) ---
	_pause_overlay = PanelContainer.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.0, 0.0, 0.0, 0.85), Color(0.2, 0.3, 0.45, 0.5), 0, 0, 0)
	)
	
	var pause_vbox := VBoxContainer.new()
	pause_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_vbox.add_theme_constant_override("separation", 20)
	_pause_overlay.add_child(pause_vbox)
	
	var pause_title := Label.new()
	pause_title.text = "PAUSED"
	pause_title.add_theme_font_size_override("font_size", 48)
	pause_title.add_theme_color_override("font_color", Color.WHITE)
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_vbox.add_child(pause_title)
	
	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.custom_minimum_size = Vector2(240, 60)
	_style_button(resume_btn, Color(0.04, 0.24, 0.17), Color(0.16, 0.70, 0.45), Color(0.45, 0.95, 0.70), 10)
	resume_btn.add_theme_font_size_override("font_size", 22)
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_vbox.add_child(resume_btn)
	
	var pause_restart_btn := Button.new()
	pause_restart_btn.text = "RESTART"
	pause_restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_restart_btn.custom_minimum_size = Vector2(240, 60)
	_style_button(pause_restart_btn, Color(0.12, 0.16, 0.24), Color(0.25, 0.31, 0.42), Color(0.9, 0.94, 0.98), 8)
	pause_restart_btn.add_theme_font_size_override("font_size", 20)
	pause_restart_btn.pressed.connect(_on_restart_btn_pressed)
	pause_vbox.add_child(pause_restart_btn)
	
	var quit_btn := Button.new()
	quit_btn.text = "QUIT TO MENU"
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_btn.custom_minimum_size = Vector2(240, 60)
	_style_button(quit_btn, Color(0.32, 0.06, 0.06), Color(0.95, 0.28, 0.28), Color(1.0, 0.84, 0.84), 8)
	quit_btn.add_theme_font_size_override("font_size", 20)
	quit_btn.pressed.connect(_on_quit_pressed)
	pause_vbox.add_child(quit_btn)
	
	_pause_overlay.add_child(pause_vbox)
	_pause_overlay.move_child(_pause_overlay, 0)  # Move to top layer
	outer_vbox.add_child(_pause_overlay)

	# --- SPACER ---
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(spacer)

	# --- BOTTOM CENTER COLLAPSIBLE CONTROL DOCK ---
	var bottom_center := VBoxContainer.new()
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_center.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_center.alignment = BoxContainer.ALIGNMENT_END
	bottom_center.add_theme_constant_override("separation", 4)
	outer_vbox.add_child(bottom_center)

	_toggle_dock_btn = Button.new()
	_toggle_dock_btn.text = "Hide Controls (H)"
	_toggle_dock_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_button(_toggle_dock_btn, Color(0.03, 0.05, 0.10, 0.90), Color(0.24, 0.30, 0.42, 0.85), Color(0.82, 0.86, 0.92), 8)
	_toggle_dock_btn.pressed.connect(_on_toggle_dock_pressed)
	bottom_center.add_child(_toggle_dock_btn)

	_dock_panel = PanelContainer.new()
	_dock_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dock_panel.add_theme_stylebox_override(
		"panel",
		_make_card_style(Color(0.03, 0.05, 0.10, 0.92), Color(0.24, 0.30, 0.42, 0.85), 14, 16, 12)
	)
	bottom_center.add_child(_dock_panel)

	var dock_vbox := VBoxContainer.new()
	dock_vbox.add_theme_constant_override("separation", 8)
	_dock_panel.add_child(dock_vbox)

	var controls_row := HBoxContainer.new()
	controls_row.add_theme_constant_override("separation", 12)
	dock_vbox.add_child(controls_row)

	# Mode selector group
	var mode_group := HBoxContainer.new()
	mode_group.add_theme_constant_override("separation", 4)
	controls_row.add_child(mode_group)
	var modes := [
		[0, "Drift Score"],
		[1, "Time Trial"],
		[2, "Free Drive"],
	]
	for entry in modes:
		var m_id: int = entry[0]
		var m_btn := Button.new()
		m_btn.text = entry[1]
		m_btn.pressed.connect(_on_mode_btn_pressed.bind(m_id))
		mode_group.add_child(m_btn)
		_mode_buttons[m_id] = m_btn

	# Car selector group
	var car_group := HBoxContainer.new()
	car_group.add_theme_constant_override("separation", 4)
	controls_row.add_child(car_group)
	var presets: Array[Dictionary] = _game_controller.get_vehicle_presets() if _game_controller else []
	if presets.is_empty():
		presets = [
			{"id": "sport", "name": "Sport GT"},
			{"id": "hatch", "name": "Street Hatch"},
			{"id": "police", "name": "Interceptor"},
		]
	for p in presets:
		var c_id: String = p["id"]
		var c_btn := Button.new()
		c_btn.text = p["name"]
		c_btn.pressed.connect(_on_car_btn_pressed.bind(c_id))
		car_group.add_child(c_btn)
		_car_buttons[c_id] = c_btn

	# Action buttons group
	var action_group := HBoxContainer.new()
	action_group.add_theme_constant_override("separation", 6)
	controls_row.add_child(action_group)

	_handbrake_btn = Button.new()
	_handbrake_btn.text = "DRIFT / BRAKE"
	_handbrake_btn.button_down.connect(_on_handbrake_btn_down)
	_handbrake_btn.button_up.connect(_on_handbrake_btn_up)
	action_group.add_child(_handbrake_btn)

	_auto_gas_btn = Button.new()
	_auto_gas_btn.text = "Auto Gas: ON"
	_auto_gas_btn.pressed.connect(_on_auto_gas_btn_pressed)
	action_group.add_child(_auto_gas_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart (R)"
	_style_button(restart_btn, Color(0.12, 0.16, 0.24), Color(0.25, 0.31, 0.42), Color(0.9, 0.94, 0.98))
	restart_btn.pressed.connect(_on_restart_btn_pressed)
	action_group.add_child(restart_btn)

	# Footer line
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 16)
	dock_vbox.add_child(footer_row)

	var hint_lbl := Label.new()
	hint_lbl.text = "Steer: A / D, Arrows, or Drag Screen • Handbrake Drift: Space • Auto Gas: G • Restart: R"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.58, 0.64, 0.74))
	footer_row.add_child(hint_lbl)

	_slip_footer_label = Label.new()
	_slip_footer_label.text = "Slip Angle: 0°"
	_slip_footer_label.add_theme_font_size_override("font_size", 11)
	_slip_footer_label.add_theme_color_override("font_color", Color(0.50, 0.56, 0.66))
	footer_row.add_child(_slip_footer_label)

func _process(delta: float) -> void:
	if _crash_flash_timer > 0.0:
		_crash_flash_timer = maxf(0.0, _crash_flash_timer - delta)
		if _crash_panel:
			_crash_panel.visible = _crash_flash_timer > 0.0

	_update_speed_and_lap()
	_update_score_extras()
	_update_multiplier()

func _update_speed_and_lap() -> void:
	if not _drift_controller:
		return
	if _speed_value_label and _drift_controller.has_method("get_speed"):
		var kmh := int(round(_drift_controller.get_speed() * 3.6))
		_speed_value_label.text = "%d km/h" % kmh
	if _slip_footer_label and _drift_controller.has_method("get_slip_angle"):
		var slip := int(round(_drift_controller.get_slip_angle()))
		_slip_footer_label.text = "Slip Angle: %d°" % slip

	var is_time_trial := _game_controller != null and int(_game_controller.get_mode()) == 1
	var lap_count: int = _drift_controller.get_lap_count() if _drift_controller.has_method("get_lap_count") else 0
	if _lap_card:
		_lap_card.visible = is_time_trial or lap_count > 0
		if _lap_card.visible:
			var lap_time: float = _drift_controller.get_lap_time() if _drift_controller.has_method("get_lap_time") else 0.0
			var best_lap: float = _drift_controller.get_best_lap_time() if _drift_controller.has_method("get_best_lap_time") else -1.0
			var best_str := (" • Best " + _format_lap_time(best_lap)) if best_lap > 0.0 else ""
			_lap_title_label.text = "LAP %d%s" % [lap_count + 1, best_str]
			_lap_value_label.text = _format_lap_time(lap_time)

func _update_score_extras() -> void:
	if not _drift_scoring:
		return
	if _score_title_label and _drift_scoring.has_method("get_best_score"):
		var best: int = _drift_scoring.get_best_score()
		_score_title_label.text = ("SCORE (BEST %d)" % best) if best > 0 else "SCORE"
	if _pending_label and _drift_scoring.has_method("get_pending_score"):
		var pending: int = _drift_scoring.get_pending_score()
		_pending_label.visible = pending > 0
		if pending > 0:
			_pending_label.text = "+%d" % pending

func _update_multiplier() -> void:
	if _multiplier_label and _drift_scoring and _drift_scoring.has_method("get_combo_multiplier"):
		var mult: float = _drift_scoring.get_combo_multiplier()
		_multiplier_label.visible = mult > 1.0
		if mult > 1.0:
			_multiplier_label.text = "x%.2f" % mult

func _format_lap_time(seconds: float) -> String:
	var mins := int(seconds / 60.0)
	var secs := int(fmod(seconds, 60.0))
	var cs := int(fmod(seconds, 1.0) * 100.0)
	return "%d:%02d.%02d" % [mins, secs, cs]

func _refresh_dock_states() -> void:
	var cur_mode := int(_game_controller.get_mode()) if _game_controller else 0
	for m_id in _mode_buttons.keys():
		var btn: Button = _mode_buttons[m_id]
		if int(m_id) == cur_mode:
			_style_button(btn, Color(0.84, 0.16, 0.16), Color(0.96, 0.35, 0.35), Color.WHITE)
		else:
			_style_button(btn, Color(0.08, 0.11, 0.18), Color(0.18, 0.24, 0.34), Color(0.78, 0.84, 0.92))

	var cur_car: String = _game_controller.get_vehicle_id() if _game_controller else "sport"
	for c_id in _car_buttons.keys():
		var btn: Button = _car_buttons[c_id]
		if str(c_id) == cur_car:
			_style_button(btn, Color(0.20, 0.27, 0.38), Color(0.45, 0.56, 0.72), Color.WHITE)
		else:
			_style_button(btn, Color(0.08, 0.11, 0.18), Color(0.18, 0.24, 0.34), Color(0.70, 0.76, 0.85))

	var auto_gas: bool = _input_manager.get_auto_throttle() if _input_manager else true
	if _auto_gas_btn:
		_auto_gas_btn.text = "Auto Gas: ON" if auto_gas else "Manual: W/S"
		if auto_gas:
			_style_button(_auto_gas_btn, Color(0.04, 0.24, 0.17), Color(0.16, 0.70, 0.45), Color(0.45, 0.95, 0.70))
		else:
			_style_button(_auto_gas_btn, Color(0.12, 0.16, 0.24), Color(0.25, 0.31, 0.42), Color(0.82, 0.86, 0.92))

	var hb: bool = _input_manager.is_handbrake_active() if _input_manager else false
	if _handbrake_btn:
		if hb:
			_style_button(_handbrake_btn, Color(0.90, 0.38, 0.08), Color(0.99, 0.58, 0.25), Color.WHITE)
		else:
			_style_button(_handbrake_btn, Color(0.12, 0.16, 0.24), Color(0.28, 0.34, 0.45), Color(0.92, 0.95, 0.99))

func _on_score_changed(total: int) -> void:
	if _score_value_label:
		_score_value_label.text = str(total)

func _on_best_score_changed(_best: int) -> void:
	_update_score_extras()

func _on_combo_changed(count: int) -> void:
	if _combo_panel and _combo_label:
		_combo_panel.visible = count > 0
		if count > 0:
			_combo_label.text = "COMBO %d" % count

func _on_drift_state_changed(state: int, angle: float, _speed: float) -> void:
	if not _drift_state_panel or not _drift_state_label:
		return
	var text := ""
	match state:
		1:
			text = "INITIATING..."
		2:
			text = "DRIFTING! %d°" % int(round(angle))
		3:
			text = "RECOVERING..."
	_drift_state_panel.visible = text != ""
	_drift_state_label.text = text

func _on_player_crashed(_major: bool) -> void:
	_crash_flash_timer = 0.75
	if _crash_panel:
		_crash_panel.visible = true

func _on_mode_changed(_mode: int) -> void:
	_refresh_dock_states()

func _on_vehicle_changed(_preset_id: String) -> void:
	_refresh_dock_states()

func _on_game_restarted() -> void:
	_crash_flash_timer = 0.0
	if _crash_panel:
		_crash_panel.visible = false
	_refresh_dock_states()

func _on_auto_throttle_changed(_enabled: bool) -> void:
	_refresh_dock_states()

func _on_handbrake_changed(_active: bool) -> void:
	_refresh_dock_states()

func _on_toggle_dock_pressed() -> void:
	_dock_collapsed = not _dock_collapsed
	if _dock_panel:
		_dock_panel.visible = not _dock_collapsed
	if _toggle_dock_btn:
		_toggle_dock_btn.text = "Show Controls (H)" if _dock_collapsed else "Hide Controls (H)"

func _on_mode_btn_pressed(mode_id: int) -> void:
	if _game_controller:
		_game_controller.set_mode(mode_id)

func _on_car_btn_pressed(car_id: String) -> void:
	if _game_controller:
		_game_controller.select_vehicle(car_id)

func _on_handbrake_btn_down() -> void:
	if _input_manager:
		_input_manager.set_touch_handbrake(true)

func _on_handbrake_btn_up() -> void:
	if _input_manager:
		_input_manager.set_touch_handbrake(false)

func _on_auto_gas_btn_pressed() -> void:
	if _input_manager:
		_input_manager.set_auto_throttle(not _input_manager.get_auto_throttle())

func _on_restart_btn_pressed() -> void:
	if _game_controller:
		_game_controller.request_restart()

func _on_pause_pressed() -> void:
	_is_paused = not _is_paused
	_pause_overlay.visible = _is_paused
	if _is_paused:
		get_tree().paused = true
		_pause_btn.text = "▶"
	else:
		get_tree().paused = false
		_pause_btn.text = "⏸"

func _on_resume_pressed() -> void:
	_on_pause_pressed()

func _on_quit_pressed() -> void:
	if _game_controller:
		_game_controller.request_restart()
	get_tree().paused = false
	# Could add main menu navigation here