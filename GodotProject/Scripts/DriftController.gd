extends VehicleBody3D
class_name DriftController

## DriftController — Arcade drift araç kontrolcüsü
## VehicleHandling resource'unu kullanarak fizik parametrelerini alır
## InputManager'dan steer/throttle/brake/handbrake alır, DriftScoring'a slip angle gönderir,
## 3 araç modeli değiştirir, tur sayacı, lastik dumanı ve asfalt izi üretir.

signal drift_state_changed(state: int, angle: float, speed: float)
signal crashed(major: bool)
signal lap_updated(lap_count: int, lap_time: float, best_lap_time: float)

@export var handling: Resource
@export var drift_scoring: Node

@export_node_path var fl_wheel_path: NodePath
@export_node_path var fr_wheel_path: NodePath
@export_node_path var rl_wheel_path: NodePath
@export_node_path var rr_wheel_path: NodePath
@export_node_path var body_mesh_path: NodePath

var _fl_wheel: VehicleWheel3D
var _fr_wheel: VehicleWheel3D
var _rl_wheel: VehicleWheel3D
var _rr_wheel: VehicleWheel3D
var _body_mesh: Node3D
var _car_model: Node3D
var _track: Node

var _spawn_transform: Transform3D
var _current_speed: float = 0.0
var _slip_angle: float = 0.0
var _signed_slip_angle: float = 0.0
var _steer_input: float = 0.0
var _throttle_input: float = 1.0
var _brake_input: float = 0.0
var _target_steer_angle: float = 0.0
var _current_steer_angle: float = 0.0
var _is_grounded: bool = false
var _drift_assist_active: bool = false
var _drift_assist_factor: float = 0.0
var _last_drift_time: float = 0.0
var _was_in_drift: bool = false
var _handbrake_active: bool = false
var _collision_cooldown: float = 0.0

# Weight transfer / load sensitivity state
var _prev_velocity: Vector3 = Vector3.ZERO

# Engine & Drivetrain state
var _current_rpm: float = 1000.0
var _current_gear: int = 1
var _gear_shift_timer: float = 0.0

# Tire Temperature Model
var _front_tire_temp: float = 30.0
var _rear_tire_temp: float = 30.0

# Lap tracking
var _lap_count: int = 0
var _lap_time: float = 0.0
var _best_lap_time: float = -1.0
var _last_lap_time: float = -1.0
var _passed_halfway: bool = false
var _last_progress: float = 0.0

# Visual drift effects (gl_compatibility safe)
var _rl_smoke: CPUParticles3D
var _rr_smoke: CPUParticles3D
var _skid_multimesh_inst: MultiMeshInstance3D
var _skid_multimesh: MultiMesh
var _skid_index: int = 0
var _skid_accum: float = 0.0

const SKID_MAX_COUNT := 320
const DRIFT_ENTER_ANGLE: float = 25.0
const DRIFT_EXIT_ANGLE: float = 15.0

func _ready() -> void:
	add_to_group("player")
	_spawn_transform = global_transform

	_fl_wheel = get_node_or_null(fl_wheel_path) as VehicleWheel3D
	_fr_wheel = get_node_or_null(fr_wheel_path) as VehicleWheel3D
	_rl_wheel = get_node_or_null(rl_wheel_path) as VehicleWheel3D
	_rr_wheel = get_node_or_null(rr_wheel_path) as VehicleWheel3D
	_body_mesh = get_node_or_null(body_mesh_path) as Node3D

	contact_monitor = true
	max_contacts_reported = 4
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	var gc := get_node_or_null("/root/GameController")
	if gc:
		if gc.has_method("create_handling_for_preset"):
			handling = gc.create_handling_for_preset(gc.get_vehicle_id())
		if not gc.game_restarted.is_connected(_on_game_restarted):
			gc.game_restarted.connect(_on_game_restarted)
		if not gc.vehicle_changed.is_connected(_on_vehicle_changed):
			gc.vehicle_changed.connect(_on_vehicle_changed)
		_load_vehicle_visual(gc.get_vehicle_preset())
	else:
		if not handling:
			handling = load("res://Resources/VehicleHandling.tres")
		_load_vehicle_visual({
			"id": "sport",
			"model_path": "res://Assets/Models/Vehicles/Sport Car_39.glb",
			"model_y_offset": -0.389,
			"accent_color": Color(0.85, 0.12, 0.06, 1.0),
		})

	if handling:
		mass = handling.mass

	var im := get_node_or_null("/root/InputManager")
	if im:
		if not im.steer_changed.is_connected(_on_steer_changed):
			im.steer_changed.connect(_on_steer_changed)
		if not im.throttle_changed.is_connected(_on_throttle_changed):
			im.throttle_changed.connect(_on_throttle_changed)
		if not im.brake_changed.is_connected(_on_brake_changed):
			im.brake_changed.connect(_on_brake_changed)
		if not im.handbrake_changed.is_connected(_on_handbrake_changed):
			im.handbrake_changed.connect(_on_handbrake_changed)
		_steer_input = im.get_steer_value()
		_throttle_input = im.get_throttle_value()
		_brake_input = im.get_brake_value()
		_handbrake_active = im.is_handbrake_active()

	if not drift_scoring:
		var ds := get_node_or_null("/root/DriftScoring")
		if ds:
			drift_scoring = ds
			if ds.has_method("get_best_lap_time"):
				_best_lap_time = ds.get_best_lap_time()

	_setup_wheels()
	_setup_drift_effects()
	_prev_velocity = linear_velocity
	call_deferred("_resolve_track_reference")

func _resolve_track_reference() -> void:
	_track = get_tree().get_first_node_in_group("track")
	if not _track:
		_track = get_node_or_null("../Track")
	if _track and _track.has_method("get_spawn_transform"):
		_spawn_transform = _track.get_spawn_transform()

func _load_vehicle_visual(preset: Dictionary) -> void:
	if not _body_mesh:
		return
	if _car_model and is_instance_valid(_car_model):
		_car_model.queue_free()
		_car_model = null

	var model_path: String = preset.get("model_path", "res://Assets/Models/Vehicles/Sport Car_39.glb")
	var y_offset: float = float(preset.get("model_y_offset", -0.389))
	var car_scene := load(model_path) as PackedScene
	if car_scene:
		_car_model = car_scene.instantiate() as Node3D
		if _car_model:
			_car_model.name = "VehicleVisualModel"
			_body_mesh.add_child(_car_model)
			# Don't rotate - GLB should face forward (-Z). Remove PI rotation that made car face backwards.
			_car_model.rotation.y = 0.0
			_car_model.position = Vector3(0.0, y_offset, 0.0)
			# Ensure materials are properly loaded
			_fix_materials(_car_model)
			return

	push_error("DriftRush: vehicle GLB could not be loaded; using a visible fallback mesh.")
	var fallback := MeshInstance3D.new()
	var fallback_mesh := BoxMesh.new()
	fallback_mesh.size = Vector3(1.8, 0.6, 3.8)
	fallback.mesh = fallback_mesh
	var fallback_material := StandardMaterial3D.new()
	fallback_material.albedo_color = preset.get("accent_color", Color(0.85, 0.12, 0.06, 1.0))
	fallback.material_override = fallback_material
	_car_model = fallback
	_body_mesh.add_child(_car_model)

func _fix_materials(node: Node3D) -> void:
	# Ensure GLB materials are properly loaded and not white
	for child in node.get_children():
		if child is MeshInstance3D:
			if child.mesh:
				for i in range(child.mesh.get_surface_count()):
					var mat: Material = child.mesh.surface_get_material(i)
					if mat:
						# Ensure material is properly configured
						if mat is StandardMaterial3D:
							mat.albedo_color = Color(1, 1, 1, 1)  # Ensure full white base for texture
							mat.use_vertex_colors = false
			_fix_materials(child)

func _on_vehicle_changed(preset_id: String) -> void:
	var gc := get_node_or_null("/root/GameController")
	if not gc:
		return
	handling = gc.create_handling_for_preset(preset_id)
	if handling:
		mass = handling.mass
	_load_vehicle_visual(gc.get_vehicle_preset(preset_id))
	_setup_wheels()

func _setup_wheels() -> void:
	if not handling:
		push_error("DriftRush: VehicleHandling resource is missing.")
		return

	for wheel in [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]:
		if wheel:
			wheel.suspension_travel = handling.suspension_travel
			wheel.suspension_stiffness = handling.suspension_stiffness
			wheel.damping_compression = handling.suspension_damping_compression
			wheel.damping_relaxation = handling.suspension_damping_relaxation

	for wheel in [_fl_wheel, _fr_wheel]:
		if wheel:
			wheel.steering = 0.0
			wheel.engine_force = 0.0
			wheel.brake = 0.0
			wheel.wheel_friction_slip = 2.2 * handling.front_grip_multiplier

	for wheel in [_rl_wheel, _rr_wheel]:
		if wheel:
			wheel.engine_force = 0.0
			wheel.brake = 0.0
			wheel.wheel_friction_slip = 1.8 * handling.rear_grip_multiplier

func _setup_drift_effects() -> void:
	var smoke_mesh := SphereMesh.new()
	smoke_mesh.radius = 0.24
	smoke_mesh.height = 0.48
	smoke_mesh.radial_segments = 6
	smoke_mesh.rings = 4

	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.albedo_color = Color(0.86, 0.89, 0.94, 0.55)
	smoke_mesh.material = smoke_mat

	_rl_smoke = _create_smoke_emitter("RearLeftSmoke", smoke_mesh)
	if _rl_wheel:
		_rl_wheel.add_child(_rl_smoke)
	else:
		add_child(_rl_smoke)

	_rr_smoke = _create_smoke_emitter("RearRightSmoke", smoke_mesh)
	if _rr_wheel:
		_rr_wheel.add_child(_rr_smoke)
	else:
		add_child(_rr_smoke)

	# World-space tire skidmark ring buffer (single MultiMesh draw call, gl_compatibility safe)
	_skid_multimesh = MultiMesh.new()
	_skid_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_skid_multimesh.instance_count = SKID_MAX_COUNT
	_skid_multimesh.visible_instance_count = SKID_MAX_COUNT

	var skid_box := BoxMesh.new()
	skid_box.size = Vector3(0.32, 0.014, 0.85)
	var skid_mat := StandardMaterial3D.new()
	skid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skid_mat.albedo_color = Color(0.05, 0.05, 0.07, 0.55)
	skid_box.material = skid_mat
	_skid_multimesh.mesh = skid_box

	_skid_multimesh_inst = MultiMeshInstance3D.new()
	_skid_multimesh_inst.name = "TireSkidmarks"
	_skid_multimesh_inst.top_level = true
	_skid_multimesh_inst.multimesh = _skid_multimesh
	add_child(_skid_multimesh_inst)
	_clear_skidmarks()

func _create_smoke_emitter(emitter_name: String, mesh: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = emitter_name
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.55
	p.local_coords = false
	p.mesh = mesh
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 32.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0.0, 1.4, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.position = Vector3(0.0, -0.2, 0.0)
	return p

func _clear_skidmarks() -> void:
	if not _skid_multimesh:
		return
	var hidden := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -100.0, 0.0))
	for i in range(SKID_MAX_COUNT):
		_skid_multimesh.set_instance_transform(i, hidden)
	_skid_index = 0

func _physics_process(delta: float) -> void:
	if _collision_cooldown > 0.0:
		_collision_cooldown = maxf(0.0, _collision_cooldown - delta)

	_lap_time += delta

	var grounded_count := 0
	for wheel in [_fl_wheel, _fr_wheel, _rl_wheel, _rr_wheel]:
		if wheel and wheel.is_in_contact():
			grounded_count += 1
	_is_grounded = grounded_count >= 2

	_current_speed = linear_velocity.length()

	_apply_throttle(delta)
	_interpolate_steering(delta)
	_calculate_slip_angle()
	_apply_drift_physics(delta)
	_update_suspension_visuals(delta)
	_update_drift_effects(delta)
	_update_lap_progress()

	if drift_scoring:
		drift_scoring.on_vehicle_slip_angle(_slip_angle, _current_speed)
		drift_state_changed.emit(int(drift_scoring.get_state()), _slip_angle, _current_speed)

func _apply_throttle(_delta: float) -> void:
	if not handling:
		return
	var local_vel: Vector3 = global_basis.inverse() * linear_velocity
	var forward_speed: float = -local_vel.z
	var speed_ratio: float = _current_speed / maxf(handling.max_speed, 0.01)
	
	# 1. Aerodynamics: Velocity-squared downforce and continuous drag force
	var speed_sq: float = _current_speed * _current_speed
	var downforce_val: float = speed_sq * handling.aero_downforce_coefficient
	var drag_force: Vector3 = -linear_velocity.normalized() * speed_sq * handling.aero_drag_coefficient * 0.005
	apply_central_force(drag_force)
	
	# 2. RPM & Gear calculation
	var wheel_rpm: float = absf(forward_speed) * 60.0 / (2.0 * PI * 0.34)
	if handling.gear_ratios.size() > 0:
		var current_ratio: float = handling.gear_ratios[clamp(_current_gear - 1, 0, handling.gear_ratios.size() - 1)]
		_current_rpm = clampf(handling.idle_rpm + (wheel_rpm * current_ratio * handling.final_drive), handling.idle_rpm, handling.redline_rpm)
		
		# Auto-shifting logic
		if _gear_shift_timer > 0.0:
			_gear_shift_timer -= _delta
		elif _current_rpm >= handling.redline_rpm - 200.0 and _current_gear < handling.gear_ratios.size():
			_current_gear += 1
			_gear_shift_timer = 0.3
			_current_rpm = handling.idle_rpm + 1500.0
		elif _current_rpm <= handling.idle_rpm + 800.0 and _current_gear > 1:
			_current_gear -= 1
			_gear_shift_timer = 0.3

	# 3. Torque curve evaluation
	var engine_torque: float = handling.get_engine_torque(_current_rpm, _throttle_input)
	var total_gear_ratio: float = handling.gear_ratios[clamp(_current_gear - 1, 0, handling.gear_ratios.size() - 1)] * handling.final_drive
	var driving_force: float = (engine_torque * total_gear_ratio) / 0.34
	
	var rear_engine: float = 0.0
	var front_brake: float = 0.0
	var rear_brake: float = handling.brake_force * 0.35 if _handbrake_active else 0.0

	if not _handbrake_active and _brake_input > 0.01:
		if forward_speed > 1.0:
			front_brake = handling.brake_force * 0.65 * _brake_input
			rear_brake = handling.brake_force * 0.55 * _brake_input
		else:
			rear_engine = -handling.engine_force * 0.6 * _brake_input
	elif _throttle_input > 0.01:
		rear_engine = driving_force * _throttle_input

	if _fl_wheel:
		_fl_wheel.brake = front_brake
	if _fr_wheel:
		_fr_wheel.brake = front_brake
	if _rl_wheel:
		_rl_wheel.engine_force = rear_engine
		_rl_wheel.brake = rear_brake
	if _rr_wheel:
		_rr_wheel.engine_force = rear_engine
		_rr_wheel.brake = rear_brake

func _interpolate_steering(delta: float) -> void:
	if not handling:
		return
	# InputManager emits -1 (left) .. +1 (right); Godot VehicleWheel3D positive steering turns left (+Y).
	_target_steer_angle = -_steer_input * handling.steering_lock
	var steer_step: float = handling.steering_speed * delta
	_current_steer_angle = move_toward(_current_steer_angle, _target_steer_angle, steer_step)

	var steer_rad := deg_to_rad(_current_steer_angle)
	if _fl_wheel:
		_fl_wheel.steering = steer_rad
	if _fr_wheel:
		_fr_wheel.steering = steer_rad

func _calculate_slip_angle() -> void:
	if _current_speed < 1.0:
		_slip_angle = 0.0
		_signed_slip_angle = 0.0
		return

	var local_vel := global_basis.inverse() * linear_velocity
	local_vel.y = 0.0
	if local_vel.length() < 0.1:
		_slip_angle = 0.0
		_signed_slip_angle = 0.0
		return

	var local_vel_norm := local_vel.normalized()
	var forward := Vector3(0, 0, -1)
	var dot := clampf(forward.dot(local_vel_norm), -1.0, 1.0)
	var angle_deg := rad_to_deg(acos(dot))
	_slip_angle = angle_deg
	_signed_slip_angle = -angle_deg if local_vel.x > 0.0 else angle_deg

func _apply_drift_physics(delta: float) -> void:
	if not handling:
		return

	var grip_mult: float = 1.0
	if handling.has_method("get_grip_multiplier"):
		grip_mult = handling.get_grip_multiplier(_current_speed)

	# 1. Simple Weight Transfer Calculation
	# Compute local acceleration (longitudinal & lateral) from velocity changes over delta
	var current_local_vel: Vector3 = global_basis.inverse() * linear_velocity
	var accel_local: Vector3 = (current_local_vel - (global_basis.inverse() * _prev_velocity)) / maxf(delta, 0.001)
	_prev_velocity = linear_velocity

	# Longitudinal weight transfer (acceleration = backward shift / squat, braking = forward shift / dive)
	var longitudinal_accel_norm: float = clampf(accel_local.z / 15.0, -1.0, 1.0)
	var longitudinal_transfer: float = longitudinal_accel_norm * handling.weight_transfer_coeff * handling.center_of_mass_height

	# Lateral weight transfer / centrifugal force during turns
	var lateral_accel: float = absf(current_local_vel.x * angular_velocity.y)
	var lateral_transfer: float = clampf(lateral_accel / 12.0, 0.0, 1.0) * handling.weight_transfer_coeff

	# Axle loads (Base 1.0 per axle, modified by weight transfer)
	# Positive longitudinal_transfer means accelerating (weight shifts to rear)
	var front_axle_load: float = clampf(1.0 - longitudinal_transfer - lateral_transfer * 0.5, 0.5, 1.8)
	var rear_axle_load: float = clampf(1.0 + longitudinal_transfer - lateral_transfer * 0.5, 0.5, 1.8)

	# 2. Tire Load Sensitivity (Simplified Pacejka curve approximation: Grip = Load * Peak / (1 + Load * Dropoff))
	var front_load_factor: float = (front_axle_load * handling.load_sensitivity_peak) / (1.0 + front_axle_load * handling.load_sensitivity_dropoff)
	var rear_load_factor: float = (rear_axle_load * handling.load_sensitivity_peak) / (1.0 + rear_axle_load * handling.load_sensitivity_dropoff)

	var in_drift_range: bool = false
	var can_initiate: bool = false

	if _was_in_drift:
		in_drift_range = _slip_angle >= DRIFT_EXIT_ANGLE
		can_initiate = true
	else:
		in_drift_range = _slip_angle >= DRIFT_ENTER_ANGLE
		can_initiate = _slip_angle >= handling.drift_initiation_angle

	_was_in_drift = in_drift_range

	var target_assist: float = 0.0
	var rear_grip: float = handling.rear_grip_multiplier
	if _handbrake_active:
		target_assist = 1.0
		rear_grip *= 0.2
		_drift_assist_active = true
	elif in_drift_range and _current_speed >= 2.0:
		target_assist = 0.72
		_drift_assist_active = true
		_last_drift_time = Time.get_ticks_msec() / 1000.0
	elif can_initiate and _steer_input != 0.0 and _current_speed >= 2.0:
		target_assist = 0.36
		_drift_assist_active = true
	else:
		target_assist = 0.0
		_drift_assist_active = false

	# Progressive drift-assist lerp over ~0.2s for controllable counter-steer transitions
	_drift_assist_factor = move_toward(_drift_assist_factor, target_assist, delta * 5.0)
	if not _handbrake_active:
		rear_grip *= lerpf(1.0, 0.45, _drift_assist_factor)

	# 3. Tire Temperature Model (Heating from slip/drift, cooling when gripping)
	var rear_wheel_slip: float = absf(_slip_angle) + (20.0 if _handbrake_active else 0.0)
	if rear_wheel_slip > 12.0:
		_rear_tire_temp = move_toward(_rear_tire_temp, 130.0, delta * handling.tire_heating_rate * (rear_wheel_slip / 20.0))
		_front_tire_temp = move_toward(_front_tire_temp, 100.0, delta * handling.tire_heating_rate * 0.5)
	else:
		_rear_tire_temp = move_toward(_rear_tire_temp, 40.0 + (_current_speed * 0.5), delta * handling.tire_cooling_rate)
		_front_tire_temp = move_toward(_front_tire_temp, 40.0 + (_current_speed * 0.4), delta * handling.tire_cooling_rate)

	var front_temp_mult: float = handling.get_tire_temp_multiplier(_front_tire_temp)
	var rear_temp_mult: float = handling.get_tire_temp_multiplier(_rear_tire_temp)

	# Combine base grip, speed curve, weight transfer, and load sensitivity
	var front_slip: float = 2.2 * handling.front_grip_multiplier * clampf(grip_mult, 0.5, 1.0) * front_load_factor
	var rear_slip: float = clampf(2.0 * rear_grip * grip_mult * rear_load_factor * rear_temp_mult, 0.22, 2.8)

	if _fl_wheel:
		_fl_wheel.wheel_friction_slip = front_slip
	if _fr_wheel:
		_fr_wheel.wheel_friction_slip = front_slip
	if _rl_wheel:
		_rl_wheel.wheel_friction_slip = rear_slip
	if _rr_wheel:
		_rr_wheel.wheel_friction_slip = rear_slip

func _update_suspension_visuals(delta: float) -> void:
	if not _body_mesh or not handling:
		return
	var target_roll := -_steer_input * clampf(_current_speed / maxf(handling.max_speed, 0.01), 0.0, 1.0) * 0.045
	_body_mesh.rotation.z = lerp_angle(_body_mesh.rotation.z, target_roll, clampf(delta * 5.0, 0.0, 1.0))

func _update_drift_effects(delta: float) -> void:
	var active := _is_grounded and _current_speed > 6.0 and (_was_in_drift or _handbrake_active)
	if _rl_smoke:
		_rl_smoke.emitting = active
	if _rr_smoke:
		_rr_smoke.emitting = active

	if active and _skid_multimesh:
		_skid_accum += delta * _current_speed
		if _skid_accum >= 0.65:
			_skid_accum = 0.0
			var yaw := atan2(linear_velocity.x, linear_velocity.z) if _current_speed > 0.5 else global_basis.get_euler().y
			var rot_basis := Basis(Vector3.UP, yaw)
			for wheel in [_rl_wheel, _rr_wheel]:
				if wheel:
					var pos := Vector3(wheel.global_position.x, 0.024, wheel.global_position.z)
					_skid_multimesh.set_instance_transform(_skid_index, Transform3D(rot_basis, pos))
					_skid_index = (_skid_index + 1) % SKID_MAX_COUNT

func _update_lap_progress() -> void:
	if not _track or not _track.has_method("get_track_progress"):
		return
	var progress: float = _track.get_track_progress(global_position)
	if progress > 0.4 and progress < 0.65:
		_passed_halfway = true
	if _passed_halfway and _last_progress > 0.85 and progress < 0.15:
		_passed_halfway = false
		_lap_count += 1
		_last_lap_time = _lap_time
		if _best_lap_time < 0.0 or _lap_time < _best_lap_time:
			_best_lap_time = _lap_time
			if drift_scoring and drift_scoring.has_method("record_lap_time"):
				drift_scoring.record_lap_time(_best_lap_time)
		_lap_time = 0.0
		lap_updated.emit(_lap_count, _lap_time, _best_lap_time)
	_last_progress = progress

func _on_steer_changed(value: float) -> void:
	_steer_input = clampf(value, -1.0, 1.0)

func _on_throttle_changed(value: float) -> void:
	_throttle_input = clampf(value, 0.0, 1.0)

func _on_brake_changed(value: float) -> void:
	_brake_input = clampf(value, 0.0, 1.0)

func _on_handbrake_changed(active: bool) -> void:
	set_handbrake(active)

func set_handbrake(active: bool) -> void:
	_handbrake_active = active
	if not handling:
		return
	var brake_val: float = handling.brake_force * 0.35 if active else 0.0
	if _rl_wheel:
		_rl_wheel.brake = brake_val
	if _rr_wheel:
		_rr_wheel.brake = brake_val

func _on_game_restarted() -> void:
	if _track and _track.has_method("get_spawn_transform"):
		_spawn_transform = _track.get_spawn_transform()
	global_transform = _spawn_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_current_speed = 0.0
	_slip_angle = 0.0
	_signed_slip_angle = 0.0
	_current_steer_angle = 0.0
	_was_in_drift = false
	_drift_assist_factor = 0.0
	_lap_count = 0
	_lap_time = 0.0
	_passed_halfway = false
	_last_progress = 0.0
	set_handbrake(false)
	_setup_wheels()
	_clear_skidmarks()

func get_speed() -> float:
	return _current_speed

func get_velocity() -> Vector3:
	return linear_velocity

func get_slip_angle() -> float:
	return _slip_angle

func get_signed_slip_angle() -> float:
	return _signed_slip_angle

func get_steer_angle() -> float:
	return _current_steer_angle

func get_lap_count() -> int:
	return _lap_count

func get_lap_time() -> float:
	return _lap_time

func get_best_lap_time() -> float:
	return _best_lap_time

func is_drifting() -> bool:
	return handling.is_in_drift_range(_slip_angle) if handling else false

func _on_body_entered(body: Node3D) -> void:
	if _collision_cooldown > 0.0:
		return
	if body.is_in_group("track_boundary") or body.is_in_group("obstacle"):
		_collision_cooldown = 0.5
		crashed.emit(true)
		if drift_scoring:
			drift_scoring.on_collision(true)
	elif body.is_in_group("track_exit"):
		if drift_scoring:
			drift_scoring.on_track_exit()
