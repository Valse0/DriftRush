extends Resource
class_name CameraSettings

## CameraSettings — Kamera ayarları resource'u
## M1'de CameraController bu resource'u kullanacak

@export var follow_distance: float = 12.0
@export var follow_height: float = 5.5
@export var follow_offset_side: float = 0.0

@export var position_damping: float = 8.0
@export var rotation_damping: float = 6.0
@export var height_damping: float = 10.0

@export var look_ahead_distance: float = 8.0
@export var look_ahead_damping: float = 4.0
@export var look_ahead_max_angle: float = 25.0  # degrees

@export var fov: float = 70.0
@export var fov_speed_factor: float = 0.15  # FOV increase at max speed

@export var collision_check: bool = true
@export var collision_radius: float = 0.5
@export var collision_layers: int = 1

@export var shake_intensity: float = 0.3
@export var shake_decay: float = 15.0