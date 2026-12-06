extends Resource
class_name DriftScoringConfig

## DriftScoringConfig — Drift skorlama ayarları resource'u
## M2'de DriftScoring bu resource'u kullanacak

@export var min_drift_angle: float = 15.0
@export var max_drift_angle: float = 60.0
@export var min_speed_for_drift: float = 8.0
@export var ideal_speed: float = 20.0
@export var speed_score_weight: float = 0.4
@export var angle_score_weight: float = 0.4
@export var duration_score_weight: float = 0.2

@export var combo_window: float = 2.0
@export var combo_multiplier_base: float = 1.0
@export var combo_multiplier_increment: float = 0.25
@export var max_combo_multiplier: float = 3.0

@export var line_quality_enabled: bool = true
@export var line_quality_weight: float = 0.15
@export var track_boundary_penalty: float = 0.5

@export var spin_penalty_score: int = 0
@export var collision_penalty_combo: bool = true
@export var track_exit_penalty_combo: bool = true