extends VehicleBody3D
class_name DriftController

## DriftController — Arcade drift araç kontrolcüsü
## VehicleHandling resource'unu kullanarak fizik parametrelerini alır
## InputManager'dan steer input alır, DriftScoring'a slip angle gönderir

signal drift_state_changed(state: int, angle: float, speed: float)
signal crashed(major: bool)

@export var handling: Resource
@export var drift_scoring: Node

# Wheel nodes (assigned in _ready or via inspector)
@export_node_path var fl_wheel_path: NodePath
@export_node_path var fr_wheel_path: NodePath
@export_node_path var rl_wheel_path: NodePath
@export_node_path var rr_wheel_path: NodePath
@export_node_path var body_mesh_path: NodePath

# Internal state
var _fl_wheel: VehicleWheel3D
var _fr_wheel: VehicleWheel3D
var _rl_wheel: VehicleWheel3D
var _rr_wheel: VehicleWheel3D
var _body_mesh: MeshInstance3D

var _current_speed: float = 0.0
var _slip_angle: float = 0.0
var _steer_input: float = 0.0
var _target_steer_angle: float = 0.0
var _current_steer_angle: float = 0.0
var _is_grounded: bool = false
var _drift_assist_active: bool = false
var _last_drift_time: float = 0.0
var _suspension_rest_length: float = 0.0

func _ready() -> void:
	# Wheel references
	_fl_wheel = get_node_or_null(fl_wheel_path) as VehicleWheel3D
	_fr_wheel = get_node_or_null(fr_wheel_path) as VehicleWheel3D
	_rl_wheel = get_node_or_null(rl_wheel_path) as VehicleWheel3D
	_rr_wheel = get_node_or_null(rr_wheel_path) as VehicleWheel3D
	_body_mesh = get_node_or_null(body_mesh_path) as MeshInstance3D
	
	# InputManager singleton bağla
	if Engine.has_singleton("InputManager"):
		var im = Engine.get_singleton("InputManager")
		im.steer_changed.connect(_on_steer_changed)
	
	# DriftScoring singleton
	if not drift_scoring and Engine.has_singleton("DriftScoring"):
		drift_scoring = Engine.get_singleton("DriftScoring")
	
	# Wheel setup
	_setup_wheels()
	
	# Suspension rest length kaydet
	if _fl_wheel:
		_suspension_rest_length = _fl_wheel.suspension_travel

func _setup_wheels() -> void:
	var wheels = [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]
	for wheel in wheels:
		if wheel:
			wheel.suspension_travel = handling.suspension_travel
			wheel.suspension_stiffness = handling.suspension_stiffness
			wheel.suspension_damping = handling.suspension_damping
			wheel.friction_slip = 1.0
			
	# Front wheels - steering
	for wheel in [_fl_wheel, _fr_wheel]:
		if wheel:
			wheel.steering = 0.0
	
	# Rear wheels - driven
	for wheel in [_rl_wheel, _rr_wheel]:
		if wheel:
			wheel.engine_force = 0.0
			wheel.brake = 0.0

func _physics_process(delta: float) -> void:
	# Check if any wheel is on floor
	_is_grounded = (_fl_wheel and _fl_wheel.is_in_contact()) or (_fr_wheel and _fr_wheel.is_in_contact()) or (_rl_wheel and _rl_wheel.is_in_contact()) or (_rr_wheel and _rr_wheel.is_in_contact())
	
	# Hız hesapla
	_current_speed = linear_velocity.length()
	
	# Otomatik gaz - max hıza doğru hızlan
	_apply_throttle(delta)
	
	# Steering interpolasyonu
	_interpolate_steering(delta)
	
	# Slip angle hesapla
	_calculate_slip_angle()
	
	# Drift fiziği - grip ayarlama
	_apply_drift_physics(delta)
	
	# Wheel visual updates
	_update_wheel_visuals(delta)
	
	# Suspension visual
	_update_suspension_visuals(delta)
	
	# DriftScoring'a bildir
	if drift_scoring:
		drift_scoring.on_vehicle_slip_angle(_slip_angle, _current_speed)
	
	# Drift state sinyali
	if drift_scoring:
		drift_state_changed.emit(int(drift_scoring.get_state()), _slip_angle, _current_speed)

func _apply_throttle(delta: float) -> void:
	# Basit otomatik gaz: max_speed'e doğru hızlan
	var target_speed = handling.max_speed
	var speed_diff = target_speed - _current_speed
	
	if speed_diff > 0.5:
		# Apply engine force to rear wheels
		if _rl_wheel:
			_rl_wheel.engine_force = handling.engine_force
		if _rr_wheel:
			_rr_wheel.engine_force = handling.engine_force
	else:
		if _rl_wheel:
			_rl_wheel.engine_force = 0.0
		if _rr_wheel:
			_rr_wheel.engine_force = 0.0

func _interpolate_steering(delta: float) -> void:
	# Target steer angle from input
	_target_steer_angle = _steer_input * handling.steering_lock
	
	# Smooth steering interpolation
	var steer_speed = handling.steering_speed * delta
	_current_steer_angle = lerp_angle(_current_steer_angle, _target_steer_angle, steer_speed)
	
	# Apply to front wheels (in radians)
	var steer_rad = deg_to_rad(_current_steer_angle)
	if _fl_wheel:
		_fl_wheel.steering = steer_rad
	if _fr_wheel:
		_fr_wheel.steering = steer_rad

func _calculate_slip_angle() -> void:
	if _current_speed < 1.0:
		_slip_angle = 0.0
		return
	
	# Velocity direction vs forward direction
	var forward = -global_transform.basis.z.normalized()
	var vel_dir = linear_velocity.normalized()
	
	# Angle between forward and velocity (in degrees)
	var dot = clamp(forward.dot(vel_dir), -1.0, 1.0)
	var angle = rad_to_deg(acos(dot))
	
	# Determine sign (left/right drift)
	var cross = forward.cross(vel_dir)
	if cross.y < 0:
		angle = -angle
	
	_slip_angle = abs(angle)

func _apply_drift_physics(delta: float) -> void:
	if not handling or _current_speed < 2.0:
		return
	
	# Grip multiplier based on speed
	var grip_mult = handling.get_grip_multiplier(_current_speed)
	
	# Drift state kontrolü
	var in_drift_range = handling.is_in_drift_range(_slip_angle)
	var can_initiate = handling.can_initiate_drift(_slip_angle)
	
	# Rear grip reduction during drift
	var rear_grip = handling.rear_grip_multiplier
	var front_grip = handling.front_grip_multiplier
	
	if in_drift_range:
		# Drift sürüyor - rear grip'i daha da düşür ki drift sürsün
		rear_grip *= 0.4
		_drift_assist_active = true
		_last_drift_time = Time.get_ticks_msec() / 1000.0
	elif can_initiate and _steer_input != 0.0:
		# Drift başlatma eşiğinde - hafif rear grip düşür
		rear_grip *= 0.7
		_drift_assist_active = true
	else:
		# Normal driving - drift assist kapalı
		_drift_assist_active = false
	
	# Apply grip to wheels
	if _fl_wheel:
		_fl_wheel.friction_slip = front_grip * grip_mult
	if _fr_wheel:
		_fr_wheel.friction_slip = front_grip * grip_mult
	if _rl_wheel:
		_rl_wheel.friction_slip = rear_grip * grip_mult
	if _rr_wheel:
		_rr_wheel.friction_slip = rear_grip * grip_mult
	
	# Downforce at high speeds
	var downforce = _current_speed * _current_speed * handling.downforce_coefficient
	if _rl_wheel:
		_rl_wheel.friction_slip += downforce * 0.001
	if _rr_wheel:
		_rr_wheel.friction_slip += downforce * 0.001

func _update_wheel_visuals(delta: float) -> void:
	# Wheel rotation visual handled by VehicleWheel3D automatically
	pass

func _update_suspension_visuals(delta: float) -> void:
	if not _body_mesh:
		return
	
	# Simple body lean based on lateral acceleration
	var lat_accel = 0.0
	if _current_speed > 1.0:
		var forward = -global_transform.basis.z.normalized()
		var right = global_transform.basis.x.normalized()
		var vel_dir = linear_velocity.normalized()
		lat_accel = vel_dir.dot(right) * _current_speed * 0.5
	
	# Lean body mesh (visual only)
	var target_roll = -lat_accel * 0.15
	var current_roll = _body_mesh.rotation.x
	_body_mesh.rotation.x = lerp(current_roll, target_roll, delta * 8.0)

func _on_steer_changed(value: float) -> void:
	_steer_input = clamp(value, -1.0, 1.0)

# Public getters
func get_speed() -> float:
	return _current_speed

func get_slip_angle() -> float:
	return _slip_angle

func get_steer_angle() -> float:
	return _current_steer_angle

func is_drifting() -> bool:
	return handling.is_in_drift_range(_slip_angle) if handling else false

# Collision handling
func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("track_boundary") or body.is_in_group("obstacle"):
		crashed.emit(true)
		if drift_scoring:
			drift_scoring.on_collision(true)
	elif body.is_in_group("track_exit"):
		if drift_scoring:
			drift_scoring.on_track_exit()