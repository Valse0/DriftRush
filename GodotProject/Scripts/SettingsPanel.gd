extends AcceptDialog
class_name SettingsPanel

## SettingsPanel — Oyun ayarları: ses, grafik, kontroller, hesap

signal settings_changed()

@onready var _master_volume = $Panel/SettingsList/AudioSection/MasterVolume
@onready var _sfx_volume = $Panel/SettingsList/AudioSection/SfxVolume
@onready var _music_volume = $Panel/SettingsList/AudioSection/MusicVolume
@onready var _quality_option = $Panel/SettingsList/GraphicsSection/QualityOption
@onready var _fps_cap = $Panel/SettingsList/GraphicsSection/FPSCap
@onready var _vsync = $Panel/SettingsList/GraphicsSection/VSync
@onready var _motion_blur = $Panel/SettingsList/GraphicsSection/MotionBlur
@onready var _bloom = $Panel/SettingsList/GraphicsSection/Bloom
@onready var _control_scheme = $Panel/SettingsList/ControlsSection/ControlScheme
@onready var _steering_sensitivity = $Panel/SettingsList/ControlsSection/SteeringSensitivity
@onready var _auto_center = $Panel/SettingsList/ControlsSection/AutoCenter
@onready var _haptic = $Panel/SettingsList/ControlsSection/HapticFeedback
@onready var _cloud_save = $Panel/SettingsList/AccountSection/CloudSave
@onready var _restore_purchases = $Panel/SettingsList/AccountSection/RestorePurchases
@onready var _privacy = $Panel/SettingsList/AccountSection/PrivacyPolicy
@onready var _terms = $Panel/SettingsList/AccountSection/TermsOfService
@onready var _btn_close = $Panel/TitleBar/BtnClose

func _ready() -> void:
	_load_settings()
	_connect_signals()

func _load_settings() -> void:
	var gs = GameState.instance
	
	_master_volume.value = gs.master_volume
	_sfx_volume.value = gs.sfx_volume
	_music_volume.value = gs.music_volume
	_quality_option.selected = gs.graphics_quality
	_fps_cap.selected = gs.fps_cap
	_vsync.pressed = gs.vsync
	_motion_blur.pressed = gs.motion_blur
	_bloom.pressed = gs.bloom
	_control_scheme.selected = gs.control_scheme
	_steering_sensitivity.value = gs.steering_sensitivity
	_auto_center.pressed = gs.auto_center
	_haptic.pressed = gs.haptic_feedback
	_cloud_save.pressed = gs.cloud_save

func _connect_signals() -> void:
	_master_volume.value_changed.connect(_on_master_volume_changed)
	_sfx_volume.value_changed.connect(_on_sfx_volume_changed)
	_music_volume.value_changed.connect(_on_music_volume_changed)
	_quality_option.item_selected.connect(_on_quality_changed)
	_fps_cap.item_selected.connect(_on_fps_cap_changed)
	_vsync.toggled.connect(_on_vsync_toggled)
	_motion_blur.toggled.connect(_on_motion_blur_toggled)
	_bloom.toggled.connect(_on_bloom_toggled)
	_control_scheme.item_selected.connect(_on_control_scheme_changed)
	_steering_sensitivity.value_changed.connect(_on_steering_sensitivity_changed)
	_auto_center.toggled.connect(_on_auto_center_toggled)
	_haptic.toggled.connect(_on_haptic_toggled)
	_cloud_save.toggled.connect(_on_cloud_save_toggled)
	_restore_purchases.pressed.connect(_on_restore_purchases)
	_privacy.pressed.connect(_on_privacy_pressed)
	_terms.pressed.connect(_on_terms_pressed)
	_btn_close.pressed.connect(cancel)

func _on_master_volume_changed(value: float) -> void:
	GameState.instance.master_volume = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear2db(value))
	GameState.instance.save()

func _on_sfx_volume_changed(value: float) -> void:
	GameState.instance.sfx_volume = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear2db(value))
	GameState.instance.save()

func _on_music_volume_changed(value: float) -> void:
	GameState.instance.music_volume = value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear2db(value))
	GameState.instance.save()

func _on_quality_changed(idx: int) -> void:
	GameState.instance.graphics_quality = idx
	GameState.instance.save()
	# Apply quality settings
	_apply_quality_settings(idx)

func _on_fps_cap_changed(idx: int) -> void:
	GameState.instance.fps_cap = idx
	Engine.max_fps = [30, 60, 90, 120, 0][idx]
	GameState.instance.save()

func _on_vsync_toggled(pressed: bool) -> void:
	GameState.instance.vsync = pressed
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pressed else DisplayServer.VSYNC_DISABLED)
	GameState.instance.save()

func _on_motion_blur_toggled(pressed: bool) -> void:
	GameState.instance.motion_blur = pressed
	# Apply motion blur setting
	GameState.instance.save()

func _on_bloom_toggled(pressed: bool) -> void:
	GameState.instance.bloom = pressed
	# Apply bloom setting
	GameState.instance.save()

func _on_control_scheme_changed(idx: int) -> void:
	GameState.instance.control_scheme = idx
	GameState.instance.save()

func _on_steering_sensitivity_changed(value: float) -> void:
	GameState.instance.steering_sensitivity = value
	GameState.instance.save()

func _on_auto_center_toggled(pressed: bool) -> void:
	GameState.instance.auto_center = pressed
	GameState.instance.save()

func _on_haptic_toggled(pressed: bool) -> void:
	GameState.instance.haptic_feedback = pressed
	GameState.instance.save()

func _on_cloud_save_toggled(pressed: bool) -> void:
	GameState.instance.cloud_save = pressed
	GameState.instance.save()

func _on_restore_purchases() -> void:
	# Restore IAP purchases
	pass

func _on_privacy_pressed() -> void:
	OS.shell_open("https://driftrush.com/privacy")

func _on_terms_pressed() -> void:
	OS.shell_open("https://driftrush.com/terms")