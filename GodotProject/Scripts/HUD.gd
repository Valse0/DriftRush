extends CanvasLayer
class_name HUD

## HUD — Speed, Score, Combo display

@export_node_path var speed_label_path: NodePath
@export_node_path var score_label_path: NodePath
@export_node_path var combo_label_path: NodePath
@export_node_path var drift_state_label_path: NodePath
@export_node_path var multiplier_label_path: NodePath

var _speed_label: Label
var _score_label: Label
var _combo_label: Label
var _drift_state_label: Label
var _multiplier_label: Label

var _drift_scoring: Node
var _drift_controller: Node

func _ready() -> void:
	_speed_label = get_node_or_null(speed_label_path) as Label
	_score_label = get_node_or_null(score_label_path) as Label
	_combo_label = get_node_or_null(combo_label_path) as Label
	_drift_state_label = get_node_or_null(drift_state_label_path) as Label
	_multiplier_label = get_node_or_null(multiplier_label_path) as Label
	
	# Singleton references
	if Engine.has_singleton("DriftScoring"):
		_drift_scoring = Engine.get_singleton("DriftScoring")
		_drift_scoring.score_changed.connect(_on_score_changed)
		_drift_scoring.combo_changed.connect(_on_combo_changed)
		_drift_scoring.drift_state_changed.connect(_on_drift_state_changed)
	
	# DriftController bul (scene tree'de ara)
	call_deferred("_find_drift_controller")

func _find_drift_controller() -> void:
	var controllers = get_tree().get_nodes_in_group("player")
	if controllers.size() > 0:
		_drift_controller = controllers[0]

func _process(delta: float) -> void:
	_update_speed()
	_update_multiplier()

func _update_speed() -> void:
	if _speed_label and _drift_controller and _drift_controller.has_method("get_speed"):
		var speed = _drift_controller.get_speed()
		var kmh = speed * 3.6
		_speed_label.text = "SPEED: %d km/h" % kmh

func _update_multiplier() -> void:
	if _multiplier_label and _drift_scoring and _drift_scoring.has_method("get_combo_multiplier"):
		var mult = _drift_scoring.get_combo_multiplier()
		if mult > 1.0:
			_multiplier_label.text = "x%.2f" % mult
			_multiplier_label.visible = true
		else:
			_multiplier_label.visible = false

func _on_score_changed(total: int) -> void:
	if _score_label:
		_score_label.text = "SCORE: %d" % total

func _on_combo_changed(count: int) -> void:
	if _combo_label:
		if count > 0:
			_combo_label.text = "COMBO: %d" % count
			_combo_label.visible = true
		else:
			_combo_label.visible = false

func _on_drift_state_changed(state: int, angle: float, speed: float) -> void:
	if _drift_state_label:
		var state_names = {
			0: "",  # IDLE
			1: "INITIATING...",  # INITIATING
			2: "DRIFTING! %.0f°" % angle,  # DRIFTING
			3: "RECOVERING..."  # RECOVERING
		}
		_drift_state_label.text = state_names.get(state, "")
		_drift_state_label.visible = _drift_state_label.text != ""