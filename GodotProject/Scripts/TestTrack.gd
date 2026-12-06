extends Node3D
class_name TestTrack

## TestTrack — Procedural test pist oluşturucu
## MVP için basit bir oval + chicanes pist

@export var track_width: float = 12.0
@export var track_length: float = 400.0
@export var corner_radius: float = 25.0
@export var surface_material: StandardMaterial3D
@export var boundary_material: StandardMaterial3D

var _track_mesh: ArrayMesh
var _collision_shapes: Array[CollisionShape3D] = []

func _ready() -> void:
	generate_track()

func generate_track() -> void:
	# Mevcut çocukları temizle
	for child in get_children():
		child.queue_free()
	_collision_shapes.clear()
	
	# Surface mesh oluştur
	var surface_mesh = _create_track_surface()
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = surface_mesh
	if surface_material:
		mesh_instance.set_surface_override_material(0, surface_material)
	add_child(mesh_instance)
	
	# Collision - track surface (drivable area)
	var track_col = StaticBody3D.new()
	var track_shape = CollisionShape3D.new()
	var track_box = BoxShape3D.new()
	track_box.size = Vector3(track_width + 2.0, 0.5, track_length + 50.0)
	track_shape.shape = track_box
	track_col.add_child(track_shape)
	track_col.global_position = Vector3(0, -0.25, 0)
	track_col.collision_layer = 1
	track_col.collision_mask = 1
	add_child(track_col)
	
	# Boundary walls - sol ve sağ
	_create_boundary_wall(-track_width * 0.5 - 1.0, "left_boundary")
	_create_boundary_wall(track_width * 0.5 + 1.0, "right_boundary")
	
	# Start/Finish line
	_create_start_finish_line()

func _create_track_surface() -> ArrayMesh:
	var arrays = []
	var vertices = PackedVector3Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var indices = PackedInt32Array()
	
	# Basit oval pist: 2 düz + 2 yarım daire
	var segments = 64
	var half_length = track_length * 0.5
	var radius = corner_radius
	var seg_per_section = float(segments) / 4.0
	
	# Sol straight (bottom) - sol köşeden sağ köşeye
	for i in range(int(seg_per_section) + 1):
		var t = float(i) / seg_per_section
		var x = lerp(-radius, radius, t)
		var z = -half_length
		# Left edge
		vertices.append(Vector3(x - track_width * 0.5, 0, z))
		uvs.append(Vector2(0, t * 0.25))
		normals.append(Vector3.UP)
		# Right edge
		vertices.append(Vector3(x + track_width * 0.5, 0, z))
		uvs.append(Vector2(1, t * 0.25))
		normals.append(Vector3.UP)
	
	# Sağ köşe (bottom-right quarter circle)
	for i in range(int(seg_per_section) + 1):
		var weight = float(i) / seg_per_section
		var angle = lerp(-PI/2, 0.0, weight)
		var cx = radius
		var cz = -half_length
		var dx = cos(angle) * radius
		var dz = sin(angle) * radius
		var x = cx + dx
		var z = cz + dz
		# Inner edge
		vertices.append(Vector3(x - track_width * 0.5 * cos(angle), 0, z - track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(0, 0.25 + float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
		# Outer edge
		vertices.append(Vector3(x + track_width * 0.5 * cos(angle), 0, z + track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(1, 0.25 + float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
	
	# Sağ straight (right side)
	for i in range(int(seg_per_section) + 1):
		var t = float(i) / seg_per_section
		var z = lerp(-half_length, half_length, t)
		var x = radius
		# Inner edge
		vertices.append(Vector3(x - track_width * 0.5, 0, z))
		uvs.append(Vector2(0, 0.5 + t * 0.25))
		normals.append(Vector3.UP)
		# Outer edge
		vertices.append(Vector3(x + track_width * 0.5, 0, z))
		uvs.append(Vector2(1, 0.5 + t * 0.25))
		normals.append(Vector3.UP)
	
	# Sol üst köşe (top-right quarter circle)
	for i in range(int(seg_per_section) + 1):
		var weight = float(i) / seg_per_section
		var angle = lerp(0.0, PI/2, weight)
		var cx = radius
		var cz = half_length
		var dx = cos(angle) * radius
		var dz = sin(angle) * radius
		var x = cx + dx
		var z = cz + dz
		vertices.append(Vector3(x - track_width * 0.5 * cos(angle), 0, z - track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(0, 0.75 + float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
		vertices.append(Vector3(x + track_width * 0.5 * cos(angle), 0, z + track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(1, 0.75 + float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
	
	# Sol straight (top) - right to left
	for i in range(int(seg_per_section) + 1):
		var t = float(i) / seg_per_section
		var x = lerp(radius, -radius, t)
		var z = half_length
		vertices.append(Vector3(x - track_width * 0.5, 0, z))
		uvs.append(Vector2(0, 1.0 - t * 0.25))
		normals.append(Vector3.UP)
		vertices.append(Vector3(x + track_width * 0.5, 0, z))
		uvs.append(Vector2(1, 1.0 - t * 0.25))
		normals.append(Vector3.UP)
	
	# Sol üst köşe (top-left quarter circle)
	for i in range(int(seg_per_section) + 1):
		var weight = float(i) / seg_per_section
		var angle = lerp(PI/2, PI, weight)
		var cx = -radius
		var cz = half_length
		var dx = cos(angle) * radius
		var dz = sin(angle) * radius
		var x = cx + dx
		var z = cz + dz
		vertices.append(Vector3(x - track_width * 0.5 * cos(angle), 0, z - track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(0, 1.0 - float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
		vertices.append(Vector3(x + track_width * 0.5 * cos(angle), 0, z + track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(1, 1.0 - float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
	
	# Sol straight (left side)
	for i in range(int(seg_per_section) + 1):
		var t = float(i) / seg_per_section
		var z = lerp(half_length, -half_length, t)
		var x = -radius
		vertices.append(Vector3(x - track_width * 0.5, 0, z))
		uvs.append(Vector2(0, 1.0 - t * 0.25))
		normals.append(Vector3.UP)
		vertices.append(Vector3(x + track_width * 0.5, 0, z))
		uvs.append(Vector2(1, 1.0 - t * 0.25))
		normals.append(Vector3.UP)
	
	# Sol alt köşe (bottom-left quarter circle)
	for i in range(int(seg_per_section) + 1):
		var weight = float(i) / seg_per_section
		var angle = lerp(PI, 3*PI/2, weight)
		var cx = -radius
		var cz = -half_length
		var dx = cos(angle) * radius
		var dz = sin(angle) * radius
		var x = cx + dx
		var z = cz + dz
		vertices.append(Vector3(x - track_width * 0.5 * cos(angle), 0, z - track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(0, 1.0 - float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
		vertices.append(Vector3(x + track_width * 0.5 * cos(angle), 0, z + track_width * 0.5 * sin(angle)))
		uvs.append(Vector2(1, 1.0 - float(i) / seg_per_section * 0.25))
		normals.append(Vector3.UP)
	
	# Indices - triangle strip style
	var vert_count = vertices.size()
	for i in range(0, vert_count - 2, 2):
		# Quad as two triangles
		indices.append(i)
		indices.append(i + 1)
		indices.append(i + 2)
		indices.append(i + 1)
		indices.append(i + 3)
		indices.append(i + 2)
	
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	
	var mesh = ArrayMesh.new()
	# PRIMITIVES_TRIANGLES = 0
	mesh.add_surface_from_arrays(0, arrays)
	return mesh

func _create_boundary_wall(x_pos: float, name: String) -> void:
	var wall = StaticBody3D.new()
	wall.name = name
	wall.add_to_group("track_boundary")
	
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, track_length + 50.0)
	shape.shape = box
	wall.add_child(shape)
	
	wall.global_position = Vector3(x_pos, 1.0, 0)
	wall.collision_layer = 2
	wall.collision_mask = 1
	
	if boundary_material:
		var mesh = MeshInstance3D.new()
		var box_mesh = BoxMesh.new()
		box_mesh.size = Vector3(2.0, 2.0, track_length + 50.0)
		mesh.mesh = box_mesh
		mesh.set_surface_override_material(0, boundary_material.duplicate())
		wall.add_child(mesh)
	
	add_child(wall)

func _create_start_finish_line() -> void:
	var line = MeshInstance3D.new()
	line.name = "StartFinishLine"
	
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(track_width, 0.5)
	# ORIENTATION_XZ = 1
	mesh.orientation = 1
	line.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.unshaded = true
	line.set_surface_override_material(0, mat)
	
	line.global_position = Vector3(0, 0.05, -track_length * 0.5)
	line.rotation.x = -PI/2
	add_child(line)