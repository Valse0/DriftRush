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
	
	# Collision - track surface (drivable area) - matches visual geometry
	var track_col = StaticBody3D.new()
	var track_shape = CollisionShape3D.new()
	var track_mesh = _create_track_collision_mesh()
	track_shape.shape = track_mesh
	track_col.add_child(track_shape)
	track_col.global_position = Vector3(0, -0.25, 0)
	track_col.collision_layer = 1
	track_col.collision_mask = 1
	add_child(track_col)
	
	# Boundary walls - sol ve sağ (matching track curves)
	_create_boundary_walls()
	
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

func _create_track_collision_mesh() -> StaticBody3D:
	# Create collision using multiple BoxShape3D for each track segment
	var collision_body = StaticBody3D.new()
	collision_body.collision_layer = 1
	collision_body.collision_mask = 1
	
	var segments = 32
	var half_length = track_length * 0.5
	var radius = corner_radius
	var seg_per_section = float(segments) / 4.0
	var segment_length = (track_length * 2.0 + PI * radius * 2.0) / segments
	
	# Generate collision boxes for each track segment
	var angle_step = (PI * 2.0) / segments
	
	for i in range(segments):
		var angle = i * angle_step - PI
		var next_angle = (i + 1) * angle_step - PI
		
		# Calculate segment center and orientation
		var cx = 0.0
		var cz = 0.0
		if angle >= -PI/2 and angle < 0:
			# Bottom-right quarter circle
			cx = radius
			cz = -half_length
		elif angle >= 0 and angle < PI/2:
			# Top-right quarter circle
			cx = radius
			cz = half_length
		elif angle >= PI/2 and angle < PI:
			# Top-left quarter circle
			cx = -radius
			cz = half_length
		else:
			# Bottom-left quarter circle
			cx = -radius
			cz = -half_length
		
		var segment_angle = (angle + next_angle) * 0.5
		var seg_x = 0.0
		var seg_z = 0.0
		
		if angle >= -PI/2 and angle < PI/2:
			# Right side curves and straights
			if angle >= -PI/2 and angle < 0:
				seg_x = cx + cos(segment_angle) * radius
				seg_z = cz + sin(segment_angle) * radius
			else:
				seg_x = cx + cos(segment_angle) * radius
				seg_z = cz + sin(segment_angle) * radius
		else:
			# Left side curves and straights
			seg_x = cx + cos(segment_angle) * radius
			seg_z = cz + sin(segment_angle) * radius
		
		# Determine if this segment is straight or curved
		var is_straight = false
		if (angle >= -PI/2 and next_angle <= 0 and angle >= -PI/2 and angle < 0) or \
		   (angle >= 0 and next_angle <= PI/2 and angle >= 0 and angle < PI/2) or \
		   (angle >= PI/2 and next_angle <= PI and angle >= PI/2 and angle < PI) or \
		   (angle >= -PI and next_angle <= -PI/2 and angle >= -PI and angle < -PI/2):
			# Check if it's a straight section
			if (angle < -PI/2 and next_angle > -PI/2) or (angle < 0 and next_angle > 0) or \
			   (angle < PI/2 and next_angle > PI/2) or (angle < PI and next_angle > PI):
				is_straight = true
		
		var box = BoxShape3D.new()
		var box_shape = CollisionShape3D.new()
		
		if is_straight:
			# Straight segment - longer box
			box.size = Vector3(track_width, 0.5, segment_length * 1.5)
		else:
			# Curved segment - shorter box
			box.size = Vector3(track_width, 0.5, segment_length * 1.2)
		
		box_shape.shape = box
		
		var segment_body = StaticBody3D.new()
		segment_body.add_child(box_shape)
		segment_body.global_position = Vector3(seg_x, -0.25, seg_z)
		segment_body.rotation.y = segment_angle + PI/2
		segment_body.collision_layer = 1
		segment_body.collision_mask = 1
		collision_body.add_child(segment_body)
	
	# Add a large base collision for safety
	var base_shape = CollisionShape3D.new()
	var base_box = BoxShape3D.new()
	base_box.size = Vector3(track_width + 4.0, 0.5, track_length + 50.0)
	base_shape.shape = base_box
	var base_body = StaticBody3D.new()
	base_body.add_child(base_shape)
	base_body.global_position = Vector3(0, -0.25, 0)
	base_body.collision_layer = 1
	base_body.collision_mask = 1
	collision_body.add_child(base_body)
	
	return collision_body

func _create_boundary_walls() -> void:
	# Create boundary walls using box shapes for each track segment
	var segments = 32
	var half_length = track_length * 0.5
	var radius = corner_radius
	var seg_per_section = float(segments) / 4.0
	var wall_height = 2.0
	var wall_thickness = 1.0
	var angle_step = (PI * 2.0) / segments
	
	# Create inner boundary wall
	var left_wall = StaticBody3D.new()
	left_wall.name = "left_boundary"
	left_wall.add_to_group("track_boundary")
	left_wall.collision_layer = 2
	left_wall.collision_mask = 1
	
	# Create outer boundary wall
	var right_wall = StaticBody3D.new()
	right_wall.name = "right_boundary"
	right_wall.add_to_group("track_boundary")
	right_wall.collision_layer = 2
	right_wall.collision_mask = 1
	
	for i in range(segments):
		var angle = i * angle_step - PI
		var next_angle = (i + 1) * angle_step - PI
		var segment_angle = (angle + next_angle) * 0.5
		
		# Calculate segment center
		var cx = 0.0
		var cz = 0.0
		if angle >= -PI/2 and angle < 0:
			cx = radius
			cz = -half_length
		elif angle >= 0 and angle < PI/2:
			cx = radius
			cz = half_length
		elif angle >= PI/2 and angle < PI:
			cx = -radius
			cz = half_length
		else:
			cx = -radius
			cz = -half_length
		
		var seg_x = cx + cos(segment_angle) * radius
		var seg_z = cz + sin(segment_angle) * radius
		
		# Inner boundary (left/inner edge)
		var inner_x = cx + cos(segment_angle) * (radius - track_width * 0.5)
		var inner_z = cz + sin(segment_angle) * (radius - track_width * 0.5)
		
		var inner_box = BoxShape3D.new()
		inner_box.size = Vector3(wall_thickness, wall_height, (PI * radius * 2.0 / segments) * 1.2)
		var inner_shape = CollisionShape3D.new()
		inner_shape.shape = inner_box
		
		var inner_body = StaticBody3D.new()
		inner_body.add_child(inner_shape)
		inner_body.global_position = Vector3(inner_x, wall_height * 0.5, inner_z)
		inner_body.rotation.y = segment_angle + PI/2
		inner_body.collision_layer = 2
		inner_body.collision_mask = 1
		left_wall.add_child(inner_body)
		
		# Outer boundary (right/outer edge)
		var outer_x = cx + cos(segment_angle) * (radius + track_width * 0.5)
		var outer_z = cz + sin(segment_angle) * (radius + track_width * 0.5)
		
		var outer_box = BoxShape3D.new()
		outer_box.size = Vector3(wall_thickness, wall_height, (PI * radius * 2.0 / segments) * 1.2)
		var outer_shape = CollisionShape3D.new()
		outer_shape.shape = outer_box
		
		var outer_body = StaticBody3D.new()
		outer_body.add_child(outer_shape)
		outer_body.global_position = Vector3(outer_x, wall_height * 0.5, outer_z)
		outer_body.rotation.y = segment_angle + PI/2
		outer_body.collision_layer = 2
		outer_body.collision_mask = 1
		right_wall.add_child(outer_body)
	
	# Position walls
	left_wall.global_position = Vector3(0, 0, 0)
	right_wall.global_position = Vector3(0, 0, 0)
	
	if boundary_material:
		# Add visual meshes for boundaries (simple boxes)
		var left_mesh = MeshInstance3D.new()
		var left_box_mesh = BoxMesh.new()
		left_box_mesh.size = Vector3(wall_thickness, wall_height, track_length * 2.0 + PI * radius * 2.0)
		left_mesh.mesh = left_box_mesh
		left_mesh.set_surface_override_material(0, boundary_material.duplicate())
		left_wall.add_child(left_mesh)
		
		var right_mesh = MeshInstance3D.new()
		var right_box_mesh = BoxMesh.new()
		right_box_mesh.size = Vector3(wall_thickness, wall_height, track_length * 2.0 + PI * radius * 2.0)
		right_mesh.mesh = right_box_mesh
		right_mesh.set_surface_override_material(0, boundary_material.duplicate())
		right_wall.add_child(right_mesh)
	
	add_child(left_wall)
	add_child(right_wall)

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