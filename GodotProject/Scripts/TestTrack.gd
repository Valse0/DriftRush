extends Node3D
class_name TestTrack

## TestTrack — 1.2km Catmull-Rom technical drift circuit using KayKit City Builder Bits
## and Modular Race Track Props, with procedural asphalt/curbs, aligned collisions,
## guardrails, corner warning signs, trees, rocks, spectator fences, and city skyline.

@export var track_width: float = 18.0
@export var surface_material: StandardMaterial3D
@export var boundary_material: StandardMaterial3D

const SUBDIVISIONS_PER_SEGMENT := 16

const CONTROL_POINTS: Array[Vector2] = [
	Vector2(-75.0, -170.0),
	Vector2(0.0, -170.0),
	Vector2(75.0, -170.0),
	Vector2(148.0, -142.0),
	Vector2(168.0, -72.0),
	Vector2(112.0, -6.0),
	Vector2(155.0, 72.0),
	Vector2(128.0, 152.0),
	Vector2(25.0, 182.0),
	Vector2(-90.0, 158.0),
	Vector2(-155.0, 82.0),
	Vector2(-120.0, -6.0),
	Vector2(-162.0, -92.0),
	Vector2(-135.0, -152.0),
]

var _centerline: PackedVector3Array = PackedVector3Array()
var _tangents: PackedVector3Array = PackedVector3Array()
var _normals: PackedVector3Array = PackedVector3Array()
var _cumulative_lengths: PackedFloat32Array = PackedFloat32Array()
var _total_length: float = 0.0
var _asset_cache: Dictionary = {}

func _ready() -> void:
	add_to_group("track")
	generate_track()

func generate_track() -> void:
	for child in get_children():
		child.queue_free()

	_build_centerline_data()
	_create_ground_plane()
	_create_track_surface_mesh()
	_create_track_collision_mesh()
	_create_boundary_walls()
	_create_start_finish_gantry()
	_create_corner_signs_and_pylons()
	_populate_environment_packs()

func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	var x := 0.5 * (
		(2.0 * p1.x)
		+ (-p0.x + p2.x) * t
		+ (2.0 * p0.x - 5.0 * p1.x + 4.0 * p2.x - p3.x) * t2
		+ (-p0.x + 3.0 * p1.x - 3.0 * p2.x + p3.x) * t3
	)
	var z := 0.5 * (
		(2.0 * p1.y)
		+ (-p0.y + p2.y) * t
		+ (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2
		+ (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3
	)
	return Vector3(x, 0.0, z)

func _build_centerline_data() -> void:
	_centerline.clear()
	_tangents.clear()
	_normals.clear()
	_cumulative_lengths.clear()
	_total_length = 0.0

	var ctrl_count := CONTROL_POINTS.size()
	for i in range(ctrl_count):
		var p0 := CONTROL_POINTS[(i - 1 + ctrl_count) % ctrl_count]
		var p1 := CONTROL_POINTS[i]
		var p2 := CONTROL_POINTS[(i + 1) % ctrl_count]
		var p3 := CONTROL_POINTS[(i + 2) % ctrl_count]
		for s in range(SUBDIVISIONS_PER_SEGMENT):
			var t := float(s) / SUBDIVISIONS_PER_SEGMENT
			_centerline.append(_catmull_rom(p0, p1, p2, p3, t))

	var n := _centerline.size()
	for i in range(n):
		var prev := _centerline[(i - 1 + n) % n]
		var curr := _centerline[i]
		var next := _centerline[(i + 1) % n]
		var tan := (next - prev).normalized()
		var outward := Vector3(tan.z, 0.0, -tan.x).normalized()
		_tangents.append(tan)
		_normals.append(outward)
		_cumulative_lengths.append(_total_length)
		_total_length += curr.distance_to(next)

func get_spawn_transform() -> Transform3D:
	var pos := Vector3(0.0, 0.65, -170.0)
	var basis := Basis(Vector3.UP, -PI / 2.0)
	return Transform3D(basis, pos)

func get_track_progress(world_pos: Vector3) -> float:
	var n := _centerline.size()
	if n == 0 or _total_length <= 0.0:
		return 0.0
	var best_dist_sq := INF
	var best_idx := 0
	var best_t := 0.0
	for i in range(n):
		var a := _centerline[i]
		var b := _centerline[(i + 1) % n]
		var ab_x := b.x - a.x
		var ab_z := b.z - a.z
		var ab_len_sq := ab_x * ab_x + ab_z * ab_z
		var t := 0.0
		if ab_len_sq > 0.0001:
			t = clampf(((world_pos.x - a.x) * ab_x + (world_pos.z - a.z) * ab_z) / ab_len_sq, 0.0, 1.0)
		var px := a.x + ab_x * t
		var pz := a.z + ab_z * t
		var dx := world_pos.x - px
		var dz := world_pos.z - pz
		var d_sq := dx * dx + dz * dz
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_idx = i
			best_t = t
	var next_idx := (best_idx + 1) % n
	var seg_len := _centerline[best_idx].distance_to(_centerline[next_idx])
	return (_cumulative_lengths[best_idx] + seg_len * best_t) / _total_length

func _is_clear_of_track(x: float, z: float, min_clearance: float) -> bool:
	var min_sq := min_clearance * min_clearance
	for i in range(0, _centerline.size(), 2):
		var p := _centerline[i]
		var dx := x - p.x
		var dz := z - p.z
		if dx * dx + dz * dz < min_sq:
			return false
	return true

func _instantiate_asset(res_path: String) -> Node3D:
	if not _asset_cache.has(res_path):
		_asset_cache[res_path] = load(res_path)
	var res = _asset_cache[res_path]
	if res is PackedScene:
		return res.instantiate() as Node3D
	elif res is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = res
		return mi
	return null

func _create_asphalt_texture() -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.155, 0.175, 1.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _i in range(2800):
		var gx := rng.randi_range(0, size - 1)
		var gy := rng.randi_range(0, size - 1)
		var v := rng.randf_range(0.11, 0.21)
		img.set_pixel(gx, gy, Color(v, v + 0.008, v + 0.018, 1.0))

	var curb_w := 14
	var stripe_h := size / 8
	for y in range(size):
		var stripe_idx := int(y / stripe_h)
		var curb_col := Color(0.86, 0.15, 0.15, 1.0) if (stripe_idx % 2 == 0) else Color(0.95, 0.96, 0.98, 1.0)
		for x in range(curb_w):
			img.set_pixel(x, y, curb_col)
			img.set_pixel(size - 1 - x, y, curb_col)
		for x in range(curb_w + 3, curb_w + 6):
			img.set_pixel(x, y, Color(0.95, 0.97, 0.99, 1.0))
			img.set_pixel(size - 1 - x, y, Color(0.95, 0.97, 0.99, 1.0))
		if (y % 64) >= 10 and (y % 64) < 46:
			for x in range(126, 130):
				img.set_pixel(x, y, Color(0.98, 0.80, 0.08, 1.0))

	return ImageTexture.create_from_image(img)

func _create_checker_texture() -> ImageTexture:
	var w := 128
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c_idx := int(x / 8)
			var r_idx := int(y / 8)
			var col := Color(0.97, 0.98, 0.99, 1.0) if ((c_idx + r_idx) % 2 == 0) else Color(0.06, 0.09, 0.16, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _create_ground_plane() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = 1
	ground.collision_mask = 1

	var ground_mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1800.0, 1800.0)
	ground_mesh_inst.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.24, 0.17, 1.0)
	mat.roughness = 0.96
	ground_mesh_inst.set_surface_override_material(0, mat)
	ground_mesh_inst.position = Vector3(0.0, -0.05, 0.0)
	ground.add_child(ground_mesh_inst)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1800.0, 1.0, 1800.0)
	col.shape = box
	col.position = Vector3(0.0, -0.55, 0.0)
	ground.add_child(col)

	add_child(ground)

func _create_track_surface_mesh() -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var point_count := _centerline.size()
	var half_width := track_width * 0.5

	for i in range(point_count + 1):
		var idx := i % point_count
		var nrm := _normals[idx]
		vertices.append(_centerline[idx] - nrm * half_width)
		vertices.append(_centerline[idx] + nrm * half_width)
		var v := (float(i) / point_count) * 115.0
		uvs.append(Vector2(0.0, v))
		uvs.append(Vector2(1.0, v))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)

	for i in range(point_count):
		var a := i * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		indices.append(a)
		indices.append(b)
		indices.append(c)
		indices.append(b)
		indices.append(d)
		indices.append(c)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "TrackSurface"
	mesh_instance.mesh = mesh
	if surface_material:
		mesh_instance.set_surface_override_material(0, surface_material)
	else:
		var asphalt := StandardMaterial3D.new()
		asphalt.albedo_texture = _create_asphalt_texture()
		asphalt.roughness = 0.88
		asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_instance.set_surface_override_material(0, asphalt)
	add_child(mesh_instance)

func _create_track_collision_mesh() -> void:
	var collision_body := StaticBody3D.new()
	collision_body.name = "TrackFloorCollision"
	collision_body.collision_layer = 1
	collision_body.collision_mask = 1

	var point_count := _centerline.size()
	for i in range(point_count):
		var p0 := _centerline[i]
		var p1 := _centerline[(i + 1) % point_count]
		var seg_vec := p1 - p0
		var seg_len := seg_vec.length()
		if seg_len < 0.05:
			continue

		var seg_dir := seg_vec / seg_len
		var seg_center := (p0 + p1) * 0.5
		var seg_yaw := atan2(seg_dir.x, seg_dir.z)

		var box := BoxShape3D.new()
		box.size = Vector3(track_width + 2.0, 1.0, seg_len * 1.18)
		var col_shape := CollisionShape3D.new()
		col_shape.shape = box
		col_shape.position = Vector3(seg_center.x, -0.5, seg_center.z)
		col_shape.rotation.y = seg_yaw
		collision_body.add_child(col_shape)

	add_child(collision_body)

func _create_boundary_walls() -> void:
	var wall_height := 1.05
	var wall_thickness := 0.85
	var wall_offset := track_width * 0.5 + 0.55

	var wall_mat: StandardMaterial3D
	if boundary_material:
		wall_mat = boundary_material
	else:
		wall_mat = StandardMaterial3D.new()
		wall_mat.albedo_color = Color(0.86, 0.92, 0.99, 1.0)
		wall_mat.roughness = 0.45
		wall_mat.metallic = 0.35

	var inner_wall := StaticBody3D.new()
	inner_wall.name = "inner_boundary"
	inner_wall.add_to_group("track_boundary")
	inner_wall.collision_layer = 2
	inner_wall.collision_mask = 1

	var outer_wall := StaticBody3D.new()
	outer_wall.name = "outer_boundary"
	outer_wall.add_to_group("track_boundary")
	outer_wall.collision_layer = 2
	outer_wall.collision_mask = 1

	var point_count := _centerline.size()
	for i in range(point_count):
		var p0 := _centerline[i]
		var p1 := _centerline[(i + 1) % point_count]
		var seg_vec := p1 - p0
		var seg_len := seg_vec.length()
		if seg_len < 0.05:
			continue

		var seg_dir := seg_vec / seg_len
		var seg_center := (p0 + p1) * 0.5
		var outward := Vector3(seg_dir.z, 0.0, -seg_dir.x).normalized()
		var seg_yaw := atan2(seg_dir.x, seg_dir.z)
		var box_len := seg_len * 1.15

		var inner_pos := seg_center - outward * wall_offset
		inner_pos.y = wall_height * 0.5
		_add_wall_segment(inner_wall, inner_pos, seg_yaw, Vector3(wall_thickness, wall_height, box_len), wall_mat)

		var outer_pos := seg_center + outward * wall_offset
		outer_pos.y = wall_height * 0.5
		_add_wall_segment(outer_wall, outer_pos, seg_yaw, Vector3(wall_thickness, wall_height, box_len), wall_mat)

	add_child(inner_wall)
	add_child(outer_wall)

func _add_wall_segment(
	parent_body: StaticBody3D,
	pos: Vector3,
	yaw: float,
	size: Vector3,
	mat: Material
) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var col := CollisionShape3D.new()
	col.shape = box
	col.position = pos
	col.rotation.y = yaw
	parent_body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	mesh_inst.set_surface_override_material(0, mat)
	mesh_inst.position = pos
	mesh_inst.rotation.y = yaw
	parent_body.add_child(mesh_inst)

func _create_start_finish_gantry() -> void:
	var finish_z := -170.0
	var half_w := track_width * 0.5

	# Checkered strip on road
	var line := MeshInstance3D.new()
	line.name = "StartFinishLine"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(3.2, track_width - 1.2)
	mesh.orientation = PlaneMesh.FACE_Y
	line.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _create_checker_texture()
	mat.roughness = 0.7
	line.set_surface_override_material(0, mat)
	line.position = Vector3(0.0, 0.025, finish_z)
	add_child(line)

	# Modular Track Pack Checkered Finish Banner
	var finish_banner := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Track_Banner_Finish_Line_Double_Checkered.obj")
	if finish_banner:
		finish_banner.name = "FinishBanner"
		finish_banner.scale = Vector3(4.2, 4.2, 6.2)
		finish_banner.position = Vector3(0.0, 0.0, finish_z - 3.1)
		add_child(finish_banner)

	# Modular Track Pack Racing Arch at Turn 1 Approach
	var sector_arch := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Track_Arch_1x4.obj")
	if sector_arch:
		sector_arch.name = "SectorRacingArch"
		sector_arch.scale = Vector3(4.2, 4.2, 5.8)
		sector_arch.position = Vector3(52.0, 0.0, finish_z - 2.9)
		add_child(sector_arch)

	# KayKit Start Grid Traffic Lights flanking Start/Finish
	for side in [-1.0, 1.0]:
		var tl := _instantiate_asset("res://Assets/Models/Environment/trafficlight_A.gltf")
		if tl:
			tl.position = Vector3(4.0, 0.0, finish_z + side * (half_w + 1.6))
			tl.rotation.y = -PI / 2.0
			tl.scale = Vector3.ONE * 7.5
			add_child(tl)

	# Spectator Railings along Main Straight Pit Side
	var x := -55.0
	while x <= 55.0:
		var rail := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Decorative_Fence_Railing.obj")
		if rail:
			rail.position = Vector3(x, -0.5, finish_z - half_w - 2.2)
			rail.scale = Vector3(4.5, 1.6, 2.0)
			add_child(rail)
		var post := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Decorative_Fence_Post.obj")
		if post:
			post.position = Vector3(x, 0.0, finish_z - half_w - 2.2)
			post.scale = Vector3(2.0, 1.8, 2.0)
			add_child(post)
		x += 9.0

func _create_corner_signs_and_pylons() -> void:
	var n := _centerline.size()
	if n == 0:
		return
	var half_w := track_width * 0.5

	# Apex pylons around curves
	var pylon_mesh := CylinderMesh.new()
	pylon_mesh.top_radius = 0.28
	pylon_mesh.bottom_radius = 0.42
	pylon_mesh.height = 1.35
	pylon_mesh.radial_segments = 10

	var pylon_mat := StandardMaterial3D.new()
	pylon_mat.albedo_color = Color(0.98, 0.45, 0.09, 1.0)
	pylon_mat.emission_enabled = true
	pylon_mat.emission = Color(0.49, 0.18, 0.07, 1.0)
	pylon_mat.emission_energy_multiplier = 0.35

	var step := maxi(1, int(n / 36))
	for i in range(0, n, step):
		var p := _centerline[i]
		var nrm := _normals[i]
		var pylon := MeshInstance3D.new()
		pylon.mesh = pylon_mesh
		pylon.set_surface_override_material(0, pylon_mat)
		pylon.position = Vector3(p.x + nrm.x * (half_w + 1.15), 0.65, p.z + nrm.z * (half_w + 1.15))
		add_child(pylon)

	# Modular Track Pack Corner Warning & Chevron Signs
	var warning_specs := [
		[34, "res://Assets/Models/TrackProps/Prop_Track_Sign_Upcoming_Curve_90.obj"],
		[66, "res://Assets/Models/TrackProps/Prop_Track_Sign_Upcoming_Esse.obj"],
		[114, "res://Assets/Models/TrackProps/Prop_Track_Sign_Upcoming_Curve_180.obj"],
		[168, "res://Assets/Models/TrackProps/Prop_Track_Sign_Upcoming_Esse.obj"],
		[198, "res://Assets/Models/TrackProps/Prop_Track_Sign_Upcoming_Curve_90.obj"],
	]
	for spec in warning_specs:
		var idx: int = spec[0] % n
		var sign_node := _instantiate_asset(spec[1])
		if sign_node:
			var p := _centerline[idx]
			var tan := _tangents[idx]
			var nrm := _normals[idx]
			sign_node.position = Vector3(p.x + nrm.x * (half_w + 2.0), 0.0, p.z + nrm.z * (half_w + 2.0))
			sign_node.rotation.y = atan2(-tan.x, -tan.z) - PI / 2.0
			sign_node.scale = Vector3.ONE * 3.4
			add_child(sign_node)

	var chevron_indices := [46, 52, 82, 98, 126, 134, 152, 184, 210]
	for raw_idx in chevron_indices:
		var idx: int = raw_idx % n
		var chev := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Track_Sign_On_Curve.obj")
		if chev:
			var p := _centerline[idx]
			var nrm := _normals[idx]
			chev.position = Vector3(p.x + nrm.x * (half_w + 2.2), 0.2, p.z + nrm.z * (half_w + 2.2))
			chev.rotation.y = atan2(-nrm.x, -nrm.z)
			chev.scale = Vector3.ONE * 2.5
			add_child(chev)

func _populate_environment_packs() -> void:
	var min_prop_clearance := track_width * 0.5 + 11.5

	# 1. KayKit City Builder Bits — Diverse Buildings & Watertower
	var building_paths := [
		"res://Assets/Models/Environment/building_A.gltf",
		"res://Assets/Models/Environment/building_B.gltf",
		"res://Assets/Models/Environment/building_C.gltf",
		"res://Assets/Models/Environment/building_D.gltf",
		"res://Assets/Models/Environment/building_E.gltf",
		"res://Assets/Models/Environment/building_F.gltf",
		"res://Assets/Models/Environment/building_G.gltf",
		"res://Assets/Models/Environment/building_H.gltf",
	]
	var building_spots := [
		# Outer northern skyline behind start/finish straight
		[-85.0, -212.0, 0.0, 8.5, 0],
		[-38.0, -214.0, 0.0, 9.5, 2],
		[15.0, -212.0, 0.0, 8.0, 4],
		[65.0, -214.0, 0.0, 9.2, 6],
		[120.0, -205.0, -0.4, 8.5, 1],
		# Outer eastern skyline
		[206.0, -140.0, -PI / 2.0, 9.0, 3],
		[212.0, -65.0, -PI / 2.0, 8.2, 5],
		[198.0, 35.0, -PI / 2.0, 9.5, 7],
		[192.0, 120.0, -PI / 2.0, 8.0, 2],
		# Outer southern skyline
		[90.0, 218.0, PI, 8.8, 0],
		[20.0, 224.0, PI, 9.6, 6],
		[-55.0, 216.0, PI, 8.4, 4],
		[-125.0, 198.0, PI * 0.85, 8.6, 1],
		# Outer western skyline
		[-202.0, 105.0, PI / 2.0, 8.8, 7],
		[-196.0, 10.0, PI / 2.0, 8.2, 3],
		[-206.0, -90.0, PI / 2.0, 9.2, 5],
		[-185.0, -182.0, 0.5, 8.0, 0],
		# Infield city plaza (safe distance inside center oval)
		[-22.0, -95.0, PI, 7.5, 2],
		[22.0, -95.0, PI, 8.2, 6],
		[-35.0, 5.0, PI / 2.0, 7.8, 4],
		[35.0, 5.0, -PI / 2.0, 8.4, 7],
		[-20.0, 92.0, 0.0, 7.6, 1],
		[24.0, 92.0, 0.0, 8.0, 3],
	]
	for spot in building_spots:
		var bx: float = spot[0]
		var bz: float = spot[1]
		if not _is_clear_of_track(bx, bz, min_prop_clearance):
			continue
		var b := _instantiate_asset(building_paths[spot[4] % building_paths.size()])
		if b:
			b.position = Vector3(bx, 0.0, bz)
			b.rotation.y = spot[2]
			b.scale = Vector3.ONE * spot[3]
			add_child(b)

	var watertower := _instantiate_asset("res://Assets/Models/Environment/watertower.gltf")
	if watertower and _is_clear_of_track(0.0, 42.0, min_prop_clearance):
		watertower.position = Vector3(0.0, 0.0, 42.0)
		watertower.scale = Vector3.ONE * 14.0
		add_child(watertower)

	# 2. Modular Race Track Pack — Coastal Lighthouse Landmark
	var lighthouse := _instantiate_asset("res://Assets/Models/TrackProps/Prop_Decorative_Lighthouse.obj")
	if lighthouse and _is_clear_of_track(0.0, -45.0, min_prop_clearance):
		lighthouse.position = Vector3(0.0, 0.0, -45.0)
		lighthouse.scale = Vector3.ONE * 3.4
		add_child(lighthouse)

	# 3. KayKit Streetlights around the circuit
	if _centerline.size() > 0:
		var light_step := maxi(1, int(_centerline.size() / 28))
		for i in range(0, _centerline.size(), light_step):
			var p := _centerline[i]
			var nrm := _normals[i]
			var post := _instantiate_asset("res://Assets/Models/Environment/streetlight.gltf")
			if post:
				post.position = Vector3(
					p.x + nrm.x * (track_width * 0.5 + 1.8),
					0.0,
					p.z + nrm.z * (track_width * 0.5 + 1.8)
				)
				post.rotation.y = atan2(-nrm.x, -nrm.z) - PI / 2.0
				post.scale = Vector3.ONE * 5.8
				add_child(post)

	# 4. KayKit Paddock Props (benches, bushes, dumpsters, hydrants along start straight)
	var paddock_props := [
		["res://Assets/Models/Environment/bench.gltf", -36.0, -183.5, 0.0, 6.0],
		["res://Assets/Models/Environment/bench.gltf", -18.0, -183.5, 0.0, 6.0],
		["res://Assets/Models/Environment/bench.gltf", 18.0, -183.5, 0.0, 6.0],
		["res://Assets/Models/Environment/bench.gltf", 36.0, -183.5, 0.0, 6.0],
		["res://Assets/Models/Environment/firehydrant.gltf", -12.0, -182.5, 0.0, 6.0],
		["res://Assets/Models/Environment/firehydrant.gltf", 12.0, -182.5, 0.0, 6.0],
		["res://Assets/Models/Environment/dumpster.gltf", -48.0, -185.0, 0.2, 6.0],
		["res://Assets/Models/Environment/dumpster.gltf", 48.0, -185.0, -0.2, 6.0],
	]
	for entry in paddock_props:
		var node := _instantiate_asset(entry[0])
		if node:
			node.position = Vector3(entry[1], 0.0, entry[2])
			node.rotation.y = entry[3]
			node.scale = Vector3.ONE * entry[4]
			add_child(node)

	# 5. Modular Track Pack Trees, Rocks & KayKit Bushes
	var tree_paths := [
		"res://Assets/Models/TrackProps/Prop_Decorative_Tree_Cedar_1.obj",
		"res://Assets/Models/TrackProps/Prop_Decorative_Tree_Elm_1.obj",
		"res://Assets/Models/TrackProps/Prop_Decorative_Tree_Elm_2.obj",
	]
	var rock_paths := [
		"res://Assets/Models/TrackProps/Prop_Decorative_Rock_1.obj",
		"res://Assets/Models/TrackProps/Prop_Decorative_Rock_2.obj",
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for _t in range(72):
		var tx := rng.randf_range(-225.0, 225.0)
		var tz := rng.randf_range(-230.0, 235.0)
		if not _is_clear_of_track(tx, tz, track_width * 0.5 + 7.0):
			continue
		if absf(tx) < 55.0 and absf(tz) < 110.0:
			continue
		var tree := _instantiate_asset(tree_paths[rng.randi_range(0, tree_paths.size() - 1)])
		if tree:
			tree.position = Vector3(tx, 0.0, tz)
			tree.rotation.y = rng.randf_range(0.0, TAU)
			tree.scale = Vector3.ONE * rng.randf_range(3.0, 4.4)
			add_child(tree)

	for _b in range(36):
		var bx := rng.randf_range(-200.0, 200.0)
		var bz := rng.randf_range(-210.0, 210.0)
		if not _is_clear_of_track(bx, bz, track_width * 0.5 + 4.5):
			continue
		var bush := _instantiate_asset("res://Assets/Models/Environment/bush.gltf")
		if bush:
			bush.position = Vector3(bx, 0.0, bz)
			bush.rotation.y = rng.randf_range(0.0, TAU)
			bush.scale = Vector3.ONE * rng.randf_range(6.0, 9.0)
			add_child(bush)

	for _r in range(28):
		var rx := rng.randf_range(-210.0, 210.0)
		var rz := rng.randf_range(-210.0, 210.0)
		if not _is_clear_of_track(rx, rz, track_width * 0.5 + 5.5):
			continue
		var rock := _instantiate_asset(rock_paths[rng.randi_range(0, rock_paths.size() - 1)])
		if rock:
			rock.position = Vector3(rx, 0.0, rz)
			rock.rotation.y = rng.randf_range(0.0, TAU)
			rock.scale = Vector3.ONE * rng.randf_range(2.8, 4.8)
			add_child(rock)