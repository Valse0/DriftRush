extends AcceptDialog
class_name DailyRewardPanel

## DailyRewardPanel — Günlük ödül çarkı animasyonlu

signal reward_claimed(reward: Dictionary)

@onready var _wheel = $Panel/WheelContainer/RewardWheel
@onready var _pointer = $Panel/WheelContainer/Pointer
@onready var _reward_label = $Panel/RewardInfo/RewardLabel
@onready var _streak_label = $Panel/RewardInfo/StreakLabel
@onready var _coins_amount = $Panel/RewardInfo/RewardPreview/CoinsPreview/CoinsAmount
@onready var _gold_amount = $Panel/RewardInfo/RewardPreview/GoldPreview/GoldAmount
@onready var _streak_label = $Panel/RewardInfo/StreakLabel
@onready var _btn_claim = $Panel/BtnClaim
@onready var _btn_close = $Panel/TitleBar/BtnClose

var _wheel_rotation: float = 0.0
var _spinning: bool = false
var _rewards: Array[Dictionary] = []
var _final_index: int = 0
var _spin_duration: float = 4.0
var _spin_timer: float = 0.0
var _spinning_active: bool = false

const REWARDS: Array[Dictionary] = [
	{"type": "coins", "amount": 500, "weight": 30},
	{"type": "coins", "amount": 1000, "weight": 20},
	{"type": "coins", "amount": 2000, "weight": 15},
	{"type": "coins", "amount": 5000, "weight": 10},
	{"type": "gold", "amount": 10, "weight": 10},
	{"type": "gold", "amount": 25, "weight": 8},
	{"type": "gold", "amount": 50, "weight": 4},
	{"type": "gold", "amount": 100, "weight": 2},
]

func _ready() -> void:
	_btn_close.pressed.connect(cancel)
	_btn_claim.pressed.connect(_on_claim_pressed)
	
	# Build reward wheel segments
	_build_wheel()
	_update_ui()

func _update_ui() -> void:
	var can_claim = GameState.instance.can_claim_daily_reward()
	_btn_claim.disabled = not can_claim
	_btn_claim.text = "CLAIM REWARD" if can_claim else "COME BACK TOMORROW"
	_btn_claim.disabled = not can_claim
	
	var streak = GameState.instance.daily_streak
	_streak_label.text = "Current Streak: %d day%s" % [GameState.instance.daily_streak, "s" if GameState.instance.daily_streak != 1 else ""]
	
	# Show preview of potential reward
	var reward = _pick_random_reward()
	_coins_amount.text = "+%d" % reward.amount if reward.type == "coins" else "+0"
	_gold_amount.text = "+%d" % reward.amount if reward.type == "gold" else "+0"

func _build_wheel() -> void:
	# Create wheel segments visually
	# This would create the visual wheel segments
	# For now, we'll use a simple texture or draw programmatically
	pass

func _on_claim_pressed() -> void:
	if not GameState.instance.can_claim_daily_reward():
		return
	
	var reward = GameState.instance.claim_daily_reward()
	if reward.get("success", false):
		var reward_data = reward.reward
		_show_reward_animation(reward_data)
	else:
		# Show error
		pass

func _show_reward_animation(reward: Dictionary) -> void:
	# Animate wheel spin
	_spin_wheel(_pick_random_reward_index())
	
	# Wait for spin to complete, then show reward
	await get_tree().create_timer(4.0).timeout
	
	# Show reward popup
	_show_reward_popup()

func _spin_wheel(target_index: int) -> void:
	var wheel_node = _wheel
	var spin_duration = 4.0
	var total_rotations = 5
	var target_angle = (360.0 / 8.0) * _final_index + (360.0 * 3)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_wheel, "rotation_degrees:y", _wheel.rotation_degrees.y + 360.0 * 5 + (360.0 / 8.0) * _final_index, 4.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT_CUBIC)
	
	await get_tree().create_timer(4.5).timeout
	
	# Show reward
	_show_reward_popup()

func _pick_random_reward_index() -> int:
	var total_weight = 0
	for r in REWARDS:
		total_weight += r.weight
	
	var rand = randf() * total_weight
	var cumulative = 0
	for i in range(REWARDS.size()):
		cumulative += REWARDS[i].weight
		if rand <= cumulative:
			return i
	return 0