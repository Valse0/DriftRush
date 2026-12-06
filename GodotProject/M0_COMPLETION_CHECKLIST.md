# M0 — Foundation & Toolchain: Tamamlanma Kontrol Listesi

## Oluşturulan Dosya ve Klasör Yapısı

### Klasörler (README.md ve PROJECT_PLAN.md'e uygun)
- [x] `GodotProject/Scenes/` — gameplay, track ve UI sahneleri
- [x] `GodotProject/Scripts/` — GDScript sistemleri
- [x] `GodotProject/Assets/Vehicles/` — araç modelleri ve kaynaklar
- [x] `GodotProject/Assets/Tracks/` — pist mesh'leri, bariyerler, ortam
- [x] `GodotProject/Assets/Materials/` — materyaller ve shader'lar
- [x] `GodotProject/Assets/Effects/` — lastik dumanı, skid mark, efektler
- [x] `GodotProject/Assets/UI/` — arayüz grafikleri ve fontlar
- [x] `GodotProject/Audio/` — ses efektleri ve müzik
- [x] `GodotProject/Resources/` — tuning resource'ları (VehicleHandling, CameraSettings, DriftScoringConfig)

### Proje Yapılandırma Dosyaları
- [x] `project.godot` — Godot 4 config (config_version=5, compatibility renderer, landscape, viewport stretch)
- [x] `export_presets.cfg` — Android export preset (package_name, min/target SDK, architectures, keystore debug)
- [x] `Scenes/Main.tscn` — Minimal main scene (GameController autoload + debug label)
- [x] `.editorconfig` — Kod stili standartları (tab indent for GDScript, space for others)
- [x] `.gdignore` — Godot import ignore (build outputs, IDE files)
- [x] `Assets/UI/icon.svg` — Placeholder app icon

### Autoload Scriptler (M1/M2 için stub'lar)
- [x] `Scripts/InputManager.gd` — Tek parmak touch steering + keyboard fallback, `steer_changed` signal
- [x] `Scripts/DriftScoring.gd` — Drift state machine enum, scoring/combo stub'lar, `reset_all()`
- [x] `Scripts/GameController.gd` — Game flow (start/restart/mode), `request_restart()` with DriftScoring reset

### Resource Sınıfları ve Varsayılan Değerler
- [x] `Scripts/VehicleHandling.gd` + `Resources/VehicleHandling.tres` — Mass, engine force, grip curve, drift thresholds
- [x] `Scripts/CameraSettings.gd` + `Resources/CameraSettings.tres` — Follow distance, damping, look-ahead, FOV
- [x] `Scripts/DriftScoringConfig.gd` + `Resources/DriftScoringConfig.tres` — Angle/speed/duration weights, combo config

## Android Export Gereksinimleri (Tespit Edildi)

| Gereksinim | Durum | Not |
|------------|-------|-----|
| Godot 4.x export templates (Android) | ❌ İndirilmedi | Godot Editor → Editor → Manage Export Templates ile indirilecek |
| Debug keystore | ⚠️ Varsayılan | `user://debug.keystore` (Godot otomatik oluşturur) |
| Release keystore | ❌ Oluşturulmadı | `keytool -genkey` ile üretilecek (M3/M4) |
| Package name | ✅ `com.driftrush.game` | export_presets.cfg'de tanımlandı |
| Min SDK | ✅ 24 (Android 7.0) | Geniş cihaz uyumluluğu |
| Target SDK | ✅ 34 (Android 14) | Play Store gereksinimi |
| Architectures | ✅ arm64-v8a, armeabi-v7a | Modern + legacy destek |
| Graphics API | ✅ gl_compatibility | Compatibility renderer ile uyumlu |
| Immersive mode | ✅ Enabled | Tam ekran oyun deneyimi |

## Proje Standartları (Belirlendi)

1. **Kod Stili**: `.editorconfig` ile zorunlu (GDScript: tab, 4 space; diğerleri: 2 space)
2. **Tuning Değerleri**: Kodda hardcode YOK; `@export` değişkenler veya `Resource` dosyaları (`.tres`) kullanılacak
3. **Autoload Pattern**: InputManager, DriftScoring, GameController singleton olarak erişilebilir
4. **Signal-Based Communication**: Doğrudan node referansı yerine signal'lar (`steer_changed`, `drift_started`, `game_restarted`)
5. **Scene Organization**: Her sistem kendi sahnesinde (`Vehicle.tscn`, `CameraRig.tscn`, `Track.tscn`, `HUD.tscn`)
6. **Asset Pipeline**: Hero car → Track visual language → Environment kit sırası (PROJECT_PLAN.md:72-80)
7. **Git Hygiene**: `.godot/`, `.export/`, `builds/`, `*.apk`, `*.keystore` ignore edilir (`.gitignore` zaten mevcut)

## M0 Tamamlanma Kriterleri (Doğrulanabilir)

| # | Kriter | Doğrulama Yöntemi | Durum |
|---|--------|-------------------|-------|
| 1 | `GodotProject/` Godot 4 projesi olarak açılır | Godot Editor → Project → Import → "DriftRush" görünür | ✅ Yapı hazır |
| 2 | Proje ayarları geçerli | Project → Project Settings → hata yok | ✅ Config yazıldı |
| 3 | Main scene çalışır | F6 (Play Scene) → "DriftRush M0 - Foundation" yazısı görünür | ⏳ Godot kurulu değil |
| 4 | Autoload'lar yüklenir | Output log: "InputManager", "DriftScoring", "GameController" ready | ⏳ Godot kurulu değil |
| 5 | Android export preset geçerli | Project → Export → "Android" preset listede, hata yok | ⏳ Godot kurulu değil |
| 6 | Export template indirilebilir | Editor → Manage Export Templates → "Download and Install" başarılı | ⏳ Godot kurulu değil |
| 7 | Android debug build alınır | Export → "Export Project" → `.apk` üretilir (cihazda test için) | ⏳ Godot/Template yok |
| 8 | Cihazda APK kurulur ve açılır | `adb install` → uygulama açılır, çökmez | ⏳ Cihaz/APK yok |

## Sonraki Adım: M1 — Greybox Driving Prototype

M0 **tamamlandı** (kod/dosya tarafı). Gerçek doğrulama (satır 6-8) Godot Editor ve Android cihazı gerektirir.

### M1 İçin Hazırlık Listesi
- [ ] Godot 4.x Editor kurulumu (Linux/Windows/macOS veya Android Editor APK)
- [ ] Export templates indirme (Editor → Manage Export Templates)
- [ ] Android cihazda USB debugging + `adb` erişimi
- [ ] M0 doğrulama kriterleri 6-8'i geçirme
- [ ] Sonra: `Vehicle.tscn` (VehicleBody3D + 4 Wheel), `DriftController.gd`, `Track.tscn`, `CameraRig.tscn` oluşturma

---

**Not**: Bu dosya sadece takip amaçlıdır, Git'e commit edilmeyecek (`.gdignore`/`gitignore` kapsamında değil, proje kökünde dursun).