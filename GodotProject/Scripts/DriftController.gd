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

# Drift state hysteresis
var _was_in_drift: bool = false
const DRIFT_ENTER_ANGLE: float = 25.0
const DRIFT_EXIT_ANGLE: float = 15.0

# Handbrake state
var _handbrake_active: bool = false

func _ready() -> void:
	# Wheel references
	_fl_wheel = get_node_or_null(fl_wheel_path) as VehicleWheel3D
	_fr_wheel = get_node_or_null(fr_wheel_path) as VehicleWheel3D
	_rl_wheel = get_node_or_null(rl_wheel_path) as VehicleWheel3D
	_rr_wheel = get_node_or_null(rr_wheel_path) as VehicleWheel3D
	_body_mesh = get_node_or_null(body_mesh_path) as MeshInstance3D
	
	# Load sport car mesh at runtime (bypasses import requirement in headless)
	if _body_mesh:
		var car_scene = load("res://Assets/Models/Vehicles/Sport Car_39.glb")
		if car_scene:
			var car_instance = car_scene.instantiate()
			if car_instance:
				var source_mesh = _find_mesh_instance(car_instance)
				if source_mesh:
					_body_mesh.mesh = source_mesh.mesh
					_body_mesh.material_override = source_mesh.material_override
				car_instance.queue_free()
		else:
			push_warning("DriftRush: vehicle GLB could not be loaded; using fallback vehicle mesh.")
			var fallback = BoxMesh.new()
			fallback.size = Vector3(1.8, 0.6, 3.8)
			_body_mesh.mesh = fallback
	
	# InputManager singleton bağla (autoload)
	var im = get_node_or_null("/root/InputManager")
	if im:
		im.steer_changed.connect(_on_steer_changed)
		im.handbrake_changed.connect(_on_handbrake_changed)
	
	# DriftScoring singleton (autoload)
	if not drift_scoring:
		var ds = get_node_or_null("/root/DriftScoring")
		if ds:
			drift_scoring = ds
	
	# Wheel setup
	_setup_wheels()
	
	# Suspension rest length kaydet
	if _fl_wheel:
		_suspension_rest_length = _fl_wheel.suspension_travel

func _find_mesh_instance(node: Node) -> MeshInstance3D:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh:
			return child
		var nested = _find_mesh_instance(child)
		if nested:
			return nested
	return null

func _setup_wheels() -> void:
	if not handling:
		push_error("DriftRush: VehicleHandling resource is missing.")
		return
	var wheels = [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]
	for wheel in wheels:
		if wheel:
			wheel.suspension_travel = handling.suspension_travel
			wheel.suspension_stiffness = handling.suspension_stiffness
			wheel.suspension_damping = handling.suspension_damping
			# friction_slip: longitudinal slip at peak friction (typically 0.15-0.25)
			# NOT a grip multiplier - keep constant
			wheel.friction_slip = 0.2
			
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
	# Check grounded: require at least 2 wheels in contact
	var grounded_count = 0
	for wheel in [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]:
		if wheel and wheel.is_in_contact():
			grounded_count += 1
	_is_grounded = grounded_count >= 2
	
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
	if not handling:
		return
	# Engine force scales with speed (torque curve simulation)
	# At low speed: full force. At max_speed: zero force.
	var speed_ratio = _current_speed / handling.max_speed
	var torque_mult = max(0.0, 1.0 - speed_ratio)
	var engine_force = handling.engine_force * torque_mult
	
	# Apply engine force to rear wheels
	if _rl_wheel:
		_rl_wheel.engine_force = engine_force
	if _rr_wheel:
		_rr_wheel.engine_force = engine_force

func _interpolate_steering(delta: float) -> void:
	if not handling:
		return
	# Target steer angle from input
	_target_steer_angle = _steer_input * handling.steering_lock
	
	# Smooth steering interpolation - clamp weight to 0-1
	var steer_speed = min(handling.steering_speed * delta, 1.0)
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
	
	# Transform velocity to LOCAL vehicle space
	# VehicleBody3D forward is -Z, so local forward = Vector3(0, 0, -1)
	var local_vel = to_local(linear_velocity)
	if local_vel.length() < 0.1:
		_slip_angle = 0.0
		return
	
	var local_vel_norm = local_vel.normalized()
	var forward = Vector3(0, 0, -1)  # Local forward
	
	# Angle between forward and velocity in local space
	var dot = clamp(forward.dot(local_vel_norm), -1.0, 1.0)
	var angle = rad_to_deg(acos(dot))
	
	# Determine sign from local velocity X (left/right)
	# Positive X = right side = right drift (negative angle convention)
	# Negative X = left side = left drift (positive angle convention)
	if local_vel_norm.x > 0:
		angle = -angle
	
	_slip_angle = abs(angle)

func _apply_drift_physics(delta: float) -> void:
	if not handling or _current_speed < 2.0:
		return
	
	# Grip multiplier based on speed (from grip curve)
	var grip_mult = handling.get_grip_multiplier(_current_speed)
	
	# Drift state kontrolü WITH HYSTERESIS
	var in_drift_range = false
	var can_initiate = false
	
	if _was_in_drift:
		# Already drifting - use exit threshold
		in_drift_range = _slip_angle >= DRIFT_EXIT_ANGLE
		can_initiate = true
	else:
		# Not drifting - use enter threshold
		in_drift_range = _slip_angle >= DRIFT_ENTER_ANGLE
		can_initiate = _slip_angle >= handling.drift_initiation_angle
	
	_was_in_drift = in_drift_range
	
	# Base grip values (NOT applied to friction_slip!)
	var rear_grip = handling.rear_grip_multiplier
	var front_grip = handling.front_grip_multiplier
	
	# Handbrake overrides drift logic
	if _handbrake_active:
		rear_grip *= 0.15  # Strong rear lock for drift initiation
		_drift_assist_active = true
	elif in_drift_range:
		# Drift sürüyor - rear grip'i düşür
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
	
	# Apply grip via engine_force/brake limits, NOT friction_slip
	# friction_slip stays constant at 0.2 (peak slip value)
	# We simulate grip reduction by limiting max engine force per wheel
	
	var max_engine_force = handling.engine_force * grip_mult
	var max_brake_force = handling.brake_force * grip_mult
	
	# Front wheels - steering only, limited lateral force via engine_force=0
	if _fl_wheel:
		_fl_wheel.engine_force = 0.0
		_fl_wheel.brake = 0.0
	if _fr_wheel:
		_fr_wheel.engine_force = 0.0
		_fr_wheel.brake = 0.0
	
	# Rear wheels - driven with grip-limited force
	# Apply rear_grip multiplier to max force
	var rear_force_limit = max_engine_force * rear_grip
	var rear_brake_limit = max_brake_force * rear_grip
	
	if _rl_wheel:
		_rl_wheel.engine_force = min(_rl_wheel.engine_force, rear_force_limit)
		_rl_wheel.brake = min(_rl_wheel.brake, rear_brake_limit)
	if _rr_wheel:
		_rr_wheel.engine_force = min(_rr_wheel.engine_force, rear_force_limit)
		_rr_wheel.brake = min(_rr_wheel.brake, rear_brake_limit)
	
	# Downforce: increases effective normal force -> more grip
	# Simulate by increasing max force limits at high speed
	var downforce = _current_speed * _current_speed * handling.downforce_coefficient
	var downforce_mult = 1.0 + (downforce * 0.001)
	
	if _rl_wheel:
		_rl_wheel.engine_force *= downforce_mult
	if _rr_wheel:
		_rr_wheel.engine_force *= downforce_mult

func _update_wheel_visuals(delta: float) -> void:
	# Wheel rotation visual handled by VehicleWheel3D automatically
	pass

func _update_suspension_visuals(delta: float) -> void:
	if not _body_mesh:
		return
	
	# Body lean based on ACTUAL suspension compression
	var total_compression = 0.0
	var wheel_count = 0
	
	for wheel in [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]:
		if wheel:
			var suspension_length = wheel.get_suspension_length()
			var compression = 1.0 - (suspension_length / wheel.suspension_travel)
			total_compression += compression
			wheel_count += 1
	
	if wheel_count > 0:
		var avg_compression = total_compression / wheel_count
		# Left/right difference creates roll
		var left_compression = 0.0
		var right_compression = 0.0
		if _fl_wheel:
			left_compression = 1.0 - (_fl_wheel.get_suspension_length() / _fl_wheel.suspension_travel)
		if _fr_wheel:
			right_compression = 1.0 - (_fr_wheel.get_suspension_length() / _fr_wheel.suspension_travel)
		if _rl_wheel:
			left_compression += 1.0 - (_rl_wheel.get_suspension_length() / _rl_wheel.suspension_travel)
		if _rr_wheel:
			right_compression += 1.0 - (_rr_wheel.get_suspension_length() / _rr_wheel.suspension_travel)
		
		var roll = (right_compression - left_compression) * 0.1
		var current_roll = _body_mesh.rotation.x
		_body_mesh.rotation.x = lerp(current_roll, roll, delta * 10.0)

func _on_steer_changed(value: float) -> void:
	_steer_input = clamp(value, -1.0, 1.0)

func _on_handbrake_changed(active: bool) -> void:
	set_handbrake(active)

# Public API for handbrake
func set_handbrake(active: bool) -> void:
	_handbrake_active = active
	if not handling:
		return
	if active and _rl_wheel and _rr_wheel:
		# Apply strong rear brake for drift initiation
		_rl_wheel.brake = handling.brake_force * 2.0
		_rr_wheel.brake = handling.brake_force * 2.0
	else:
		# Release handbrake
		if _rl_wheel:
			_rl_wheel.brake = 0.0
		if _rr_wheel:
			_rr_wheel.brake = 0.0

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