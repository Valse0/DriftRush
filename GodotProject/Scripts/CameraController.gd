extends Camera3D
class_name CameraController

## CameraController — 3/4 chase camera with smooth follow, look-ahead and drift response
## CameraSettings resource kullanır

@export var settings: Resource
@export_node_path var target_path: NodePath

var _target: Node3D
var _target_velocity: Vector3 = Vector3.ZERO
var _current_offset: Vector3 = Vector3.ZERO
var _shake_offset: Vector3 = Vector3.ZERO
var _shake_intensity: float = 0.0
var _shake_decay: float = 0.0

func _ready() -> void:
	# Explicitly activate this camera; without a current Camera3D the 3D world
	# can remain blank while CanvasLayer HUD elements continue to render.
	make_current()
	_target = get_node_or_null(target_path) as Node3D
	
	if not settings:
		settings = load("res://Resources/CameraSettings.tres")
	
	# Initial position
	if _target and settings:
		var yaw = _target.global_basis.get_euler().y
		var rotation_y = Basis(Vector3.UP, yaw)
		_current_offset = rotation_y * Vector3(settings.follow_offset_side, settings.follow_height, settings.follow_distance)
		global_position = _target.global_position + _current_offset
		look_at(_calculate_look_target())

func _physics_process(delta: float) -> void:
	if not _target or not settings:
		return
	
	# Target velocity for look-ahead
	if _target.has_method("get_velocity"):
		_target_velocity = _target.get_velocity()
	elif _target.has_method("get_speed"):
		var speed = _target.get_speed()
		var forward = -_target.global_transform.basis.z.normalized()
		_target_velocity = forward * speed
	
	# Desired position
	var desired_pos = _calculate_desired_position(delta)
	
	# Smooth position damping
	global_position = global_position.lerp(desired_pos, settings.position_damping * delta)
	
	# Look-at with look-ahead
	var look_target = _calculate_look_target()
	var target_basis = Basis.looking_at((look_target - global_position).normalized(), Vector3.UP)
	global_rotation = global_rotation.slerp(target_basis.get_euler(), settings.rotation_damping * delta)
	
	# FOV based on speed
	_update_fov(delta)
	
	# Camera shake
	_apply_shake(delta)
	
	# Collision avoidance
	if settings.collision_check:
		_avoid_collision(delta)

func _calculate_desired_position(delta: float) -> Vector3:
	if not _target or not settings:
		return global_position
	
	var target_pos = _target.global_position
	var target_basis = _target.global_basis
	
	# Base offset: behind and above
	var offset = Vector3(
		settings.follow_offset_side,
		settings.follow_height,
		settings.follow_distance
	)
	
	# Rotate offset by target's rotation (but only yaw for chase cam)
	var yaw = target_basis.get_euler().y
	var rot_y = Basis(Vector3.UP, yaw)
	offset = rot_y * offset
	
	# Height damping - smooth height changes
	var current_height = global_position.y - target_pos.y
	var target_height = offset.y
	var new_height = lerp(current_height, target_height, settings.height_damping * delta)
	offset.y = new_height
	
	return target_pos + offset + _shake_offset

func _calculate_look_target() -> Vector3:
	if not _target or not settings:
		return _target.global_position if _target else global_position + Vector3.FORWARD
	
	var target_pos = _target.global_position
	var target_basis = _target.global_basis
	
	# Look ahead in direction of travel
	var forward = -target_basis.z.normalized()
	var look_ahead = forward * settings.look_ahead_distance
	
	# Also look slightly toward velocity direction (drift look-ahead)
	if _target_velocity.length() > 1.0:
		var vel_dir = _target_velocity.normalized()
		var angle_to_vel = forward.angle_to(vel_dir)
		angle_to_vel = clamp(angle_to_vel, -deg_to_rad(settings.look_ahead_max_angle), deg_to_rad(settings.look_ahead_max_angle))
		var look_rot = Basis(Vector3.UP, angle_to_vel * 0.3)
		look_ahead = look_rot * look_ahead
	
	return target_pos + Vector3(0.0, 1.5, 0.0) + look_ahead

func _update_fov(delta: float) -> void:
	if not _target or not settings:
		return
	
	var speed = 0.0
	if _target.has_method("get_speed"):
		speed = _target.get_speed()
	elif _target_velocity.length() > 0:
		speed = _target_velocity.length()
	
	var target_fov = settings.fov + (speed / 60.0) * settings.fov * settings.fov_speed_factor
	fov = lerp(fov, target_fov, delta * 5.0)

func _apply_shake(delta: float) -> void:
	if _shake_intensity > 0.01:
		_shake_offset = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0)
		) * _shake_intensity
		_shake_intensity = max(0.0, _shake_intensity - _shake_decay * delta)
	else:
		_shake_offset = Vector3.ZERO
		_shake_intensity = 0.0

func _avoid_collision(delta: float) -> void:
	if not _target or not settings:
		return
	
	var from = _target.global_position + Vector3(0.0, settings.follow_height * 0.5, 0.0)
	var to = global_position
	var dir = (to - from).normalized()
	var dist = from.distance_to(to)
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to, settings.collision_layers)
	query.collision_mask = settings.collision_layers
	query.exclude = [_target.get_rid()] if _target else []
	
	var result = space_state.intersect_ray(query)
	if result:
		var hit_dist = from.distance_to(result.position)
		if hit_dist < dist * 0.9:
			global_position = from + dir * hit_dist * 0.95

# Public API
func add_shake(intensity: float = 0.3, decay: float = 15.0) -> void:
	_shake_intensity = max(_shake_intensity, intensity)
	_shake_decay = decay

func set_target(target: Node3D) -> void:
	_target = target
	if target_path:
		target_path = get_path_to(target)

func get_target() -> Node3D:
	return _target