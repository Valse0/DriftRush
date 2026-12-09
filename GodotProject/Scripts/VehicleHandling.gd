extends Resource
class_name VehicleHandling

## VehicleHandling — Araç fizik ayarları resource'u
## Tuning değerleri koddan ayırarak hot-reload ve designer-friendly yapı sağlar
## M1'de DriftController bu resource'u @export ederek kullanacak

@export var mass: float = 1200.0
@export var engine_force: float = 4500.0
@export var brake_force: float = 6000.0
@export var max_speed: float = 60.0
@export var drag_coefficient: float = 0.32
@export var downforce_coefficient: float = 0.15

@export var grip_curve: Curve = Curve.new()

@export var drift_initiation_angle: float = 12.0
@export var drift_sustain_min_angle: float = 15.0
@export var drift_sustain_max_angle: float = 55.0
@export var drift_recovery_rate: float = 3.5

@export var front_grip_multiplier: float = 1.0
@export var rear_grip_multiplier: float = 0.85
@export var steering_lock: float = 40.0
@export var steering_speed: float = 180.0

@export var suspension_travel: float = 0.15
@export var suspension_stiffness: float = 35.0
@export_range(0.0, 1.0, 0.01) var suspension_damping_compression: float = 0.3
@export_range(0.0, 1.0, 0.01) var suspension_damping_relaxation: float = 0.5

@export_category("Weight Transfer & Load Sensitivity")
@export var weight_transfer_coeff: float = 0.35
@export var center_of_mass_height: float = 0.5
@export var load_sensitivity_peak: float = 1.35
@export var load_sensitivity_dropoff: float = 0.5

@export_category("Engine & Drivetrain")
@export var idle_rpm: float = 1000.0
@export var peak_torque_rpm: float = 4500.0
@export var redline_rpm: float = 7000.0
@export var peak_torque: float = 320.0
@export var gear_ratios: Array[float] = [3.165, 2.05, 1.48, 1.16, 0.95]
@export var final_drive: float = 3.9

@export_category("Tire Temperature Model")
@export var tire_heating_rate: float = 1.2
@export var tire_cooling_rate: float = 0.6
@export var tire_optimal_temp: float = 90.0
@export var tire_temp_grip_influence: float = 0.15

@export_category("Aerodynamics")
@export var aero_drag_coefficient: float = 0.42
@export var aero_downforce_coefficient: float = 0.18

func _init() -> void:
	# Default grip curve setup (editorde Curve resource olarak da atanabilir)
	if grip_curve.get_point_count() == 0:
		grip_curve.add_point(Vector2(0.0, 1.0))
		grip_curve.add_point(Vector2(10.0, 1.0))
		grip_curve.add_point(Vector2(20.0, 0.85))
		grip_curve.add_point(Vector2(30.0, 0.65))
		grip_curve.add_point(Vector2(40.0, 0.45))
		grip_curve.add_point(Vector2(50.0, 0.3))
		grip_curve.add_point(Vector2(60.0, 0.2))

func get_grip_multiplier(speed: float) -> float:
	return grip_curve.sample(speed)

func is_in_drift_range(slip_angle: float) -> bool:
	return slip_angle >= drift_sustain_min_angle and slip_angle <= drift_sustain_max_angle

func can_initiate_drift(slip_angle: float) -> bool:
	return slip_angle >= drift_initiation_angle

func get_engine_torque(rpm: float, throttle: float) -> float:
	if throttle <= 0.0 or rpm < idle_rpm:
		return 0.0
	var clamped_rpm = clampf(rpm, idle_rpm, redline_rpm)
	var torque_factor: float = 0.0
	if clamped_rpm <= peak_torque_rpm:
		torque_factor = remap(clamped_rpm, idle_rpm, peak_torque_rpm, 0.6, 1.0)
	else:
		torque_factor = remap(clamped_rpm, peak_torque_rpm, redline_rpm, 1.0, 0.35)
	return peak_torque * torque_factor * throttle

func get_tire_temp_multiplier(tire_temp: float) -> float:
	var diff = absf(tire_temp - tire_optimal_temp)
	var normalized_diff = clampf(diff / 60.0, 0.0, 1.0)
	var factor = 1.0 - (normalized_diff * 0.75)
	return clampf(1.0 + (factor * tire_temp_grip_influence), 1.0 - tire_temp_grip_influence, 1.0 + tire_temp_grip_influence)
