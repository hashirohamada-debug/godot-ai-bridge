extends CharacterBody3D

# Voxel morph controller: all visible body parts are instances of one cube mesh.
const VOXEL_COUNT := 384
const VOXEL_SIZE := 0.13
const WALK_SPEED := 6.4
const GROUND_ACCELERATION := 30.0
const GROUND_DECELERATION := 38.0
const AIR_ACCELERATION := 12.0
const GRAVITY := 18.0
const TURN_SPEED := 13.0
const CAMERA_SENSITIVITY := 0.0042

var camera_pivot: Node3D
var camera: Camera3D
var voxel_visual: MultiMeshInstance3D
var collision_node: CollisionShape3D
var humanoid_collision: Shape3D
var form_label: Label
var character_parts: Array[MeshInstance3D] = []
var current_form := 0
var skin_index := 0
var skin_names := ["NÚCLEO", "ESPECTRO", "BIOFERRO"]
var morphing := false
var morph_time := 0.0
var morph_duration := 1.05
var source_positions: Array[Vector3] = []
var target_positions: Array[Vector3] = []
var scatter_positions: Array[Vector3] = []
var current_positions: Array[Vector3] = []
var form_names := ["HUMANOIDE", "CUBO", "ESFERA", "POÇA", "ÁRVORE", "VEÍCULO"]
var custom_object_name := ""
var custom_object_active := false
var custom_object_positions: Array[Vector3] = []
var absorbed_object: Node3D
var dissolved := false
var dissolve_time := 0.0
var dissolve_offsets: Array[Vector3] = []

func _ready() -> void:
	_add_voxel_system()
	_add_humanoid_collision()
	_add_camera()
	_build_initial_shape()
	_set_form_label()

func _physics_process(delta: float) -> void:
	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).limit_length(1.0)

	# Use apenas o yaw da câmera para que inclinar a câmera não distorça a direção.
	var camera_basis := camera_pivot.global_transform.basis
	var camera_forward: Vector3 = -camera_basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var camera_right: Vector3 = camera_basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var move_direction: Vector3 = (camera_right * input_vector.x - camera_forward * input_vector.y).normalized()
	var has_input: bool = input_vector.length() > 0.10 and move_direction.length() > 0.01
	var acceleration := GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
	var active_speed: float = WALK_SPEED
	match current_form:
		1: active_speed = 4.6 # Cubo: pesado e estável.
		2: active_speed = 8.2 # Esfera: deslocamento rápido.
		3: active_speed = 5.6 # Poça: baixo perfil.
		4: active_speed = 4.0 # Árvore: forma resistente.
		5: active_speed = 10.0 # Veículo: maior velocidade.
	if custom_object_active:
		active_speed = 6.0

	if has_input:
		var target_velocity := move_direction * active_speed
		velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
		if not morphing and not dissolved:
			var target_angle: float = atan2(move_direction.x, move_direction.z)
			rotation.y = lerp_angle(rotation.y, target_angle, TURN_SPEED * delta)
	else:
		var braking := GROUND_DECELERATION if is_on_floor() else AIR_ACCELERATION
		velocity.x = move_toward(velocity.x, 0.0, braking * delta)
		velocity.z = move_toward(velocity.z, 0.0, braking * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	# Câmera isométrica independente da rotação do personagem.
	if is_instance_valid(camera_pivot):
		camera_pivot.global_position = global_position + Vector3(0.0, 1.8, 0.0)

func _process(delta: float) -> void:
	if morphing:
		morph_time = minf(morph_time + delta, morph_duration)
		var t := clampf(morph_time / morph_duration, 0.0, 1.0)
		_update_morph(t)
		if t >= 1.0:
			morphing = false
			_finish_morph()
	if dissolved:
		dissolve_time += delta
		_update_dissolve()

func play_absorb_feedback() -> void:
	if morphing or dissolved:
		return
	_start_morph(_copy_positions(current_positions), _copy_positions(current_positions))

func cycle_skin() -> void:
	skin_index = (skin_index + 1) % skin_names.size()
	_apply_skin_palette()
	_set_form_label()

func _apply_skin_palette() -> void:
	if voxel_visual == null or voxel_visual.multimesh == null:
		return
	var mm := voxel_visual.multimesh
	for i in range(VOXEL_COUNT):
		var part := i % 6
		var color := Color(0.075, 0.105, 0.14)
		match skin_index:
			0: # NÚCLEO: grafite, ciano e âmbar.
				color = Color(0.075, 0.105, 0.14)
				if part == 4 or part == 5:
					color = Color(0.08, 0.72, 0.82) if i % 4 != 0 else Color(1.0, 0.48, 0.12)
			1: # ESPECTRO: porcelana escura, violeta e magenta.
				color = Color(0.24, 0.22, 0.32)
				if part == 4 or part == 5:
					color = Color(0.58, 0.30, 0.95) if i % 4 != 0 else Color(0.95, 0.22, 0.62)
			2: # BIOFERRO: verde mineral, cobre e jade.
				color = Color(0.12, 0.22, 0.17)
				if part == 4 or part == 5:
					color = Color(0.12, 0.72, 0.48) if i % 4 != 0 else Color(0.82, 0.43, 0.19)
		if i % 11 == 0:
			color = color.lightened(0.24)
		mm.set_instance_color(i, color)

func cycle_form() -> void:
	if morphing:
		return
	_release_absorbed_object()
	custom_object_active = false
	var next_form := (current_form + 1) % form_names.size()
	_start_morph(_copy_positions(current_positions), _build_form_positions(next_form))
	current_form = next_form
	_set_form_label()

func transform_into_looked_at_object() -> bool:
	if morphing:
		return false
	var target := _find_looked_at_mesh()
	if target == null:
		return false
	var object_root: Node3D = target
	if target.get_parent() is Node3D and target.get_parent() != get_tree().current_scene:
		object_root = target.get_parent() as Node3D
	var shape := _sample_mesh_shape(object_root)
	if shape.size() < 12:
		return false
	_release_absorbed_object()
	absorbed_object = object_root
	absorbed_object.visible = false
	custom_object_positions = shape
	custom_object_active = true
	custom_object_name = object_root.name.to_upper()
	_start_morph(_copy_positions(current_positions), _copy_positions(custom_object_positions))
	_set_form_label()
	return true

func _release_absorbed_object() -> void:
	if is_instance_valid(absorbed_object):
		absorbed_object.visible = true
	absorbed_object = null

func toggle_dissolve() -> void:
	if morphing:
		return
	dissolved = not dissolved
	dissolve_time = 0.0
	if dissolved:
		for i in range(VOXEL_COUNT):
			dissolve_offsets[i] = Vector3(
				sin(float(i) * 17.17) * 2.1,
				absf(cos(float(i) * 8.31)) * 2.2 + 0.3,
				cos(float(i) * 5.77) * 2.1
			)
	else:
		_release_absorbed_object()
		custom_object_active = false
		_start_morph(_copy_positions(current_positions), _build_form_positions(current_form))

func _start_morph(from_positions: Array[Vector3], to_positions: Array[Vector3]) -> void:
	morphing = true
	morph_time = 0.0
	dissolved = false
	voxel_visual.visible = true
	for i in range(VOXEL_COUNT):
		source_positions[i] = from_positions[i]
		target_positions[i] = to_positions[i]
		scatter_positions[i] = Vector3(
			sin(float(i) * 12.9898) * (1.65 + float(i % 5) * 0.1),
			0.5 + absf(cos(float(i) * 7.13)) * 2.5,
			cos(float(i) * 5.731) * (1.65 + float(i % 7) * 0.1)
		)
	_update_morph(0.0)

func _update_morph(t: float) -> void:
	var mm := voxel_visual.multimesh
	for i in range(VOXEL_COUNT):
		var p: Vector3
		var scale_factor := 1.0
		if t < 0.38:
			var out_t := _smooth(t / 0.38)
			p = source_positions[i].lerp(scatter_positions[i], out_t)
			scale_factor = lerpf(1.0, 0.72, out_t)
		else:
			var in_t := _smooth((t - 0.38) / 0.62)
			p = scatter_positions[i].lerp(target_positions[i], in_t)
			scale_factor = lerpf(0.72, 1.0, in_t)
		current_positions[i] = p
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * scale_factor), p))

func _finish_morph() -> void:
	for i in range(VOXEL_COUNT):
		current_positions[i] = target_positions[i]
		voxel_visual.multimesh.set_instance_transform(i, Transform3D(Basis(), target_positions[i]))
	_apply_collision_for_current_form()
	_set_form_label()

func _update_dissolve() -> void:
	var t := minf(dissolve_time / 0.45, 1.0)
	for i in range(VOXEL_COUNT):
		var p := target_positions[i].lerp(target_positions[i] + dissolve_offsets[i], _smooth(t))
		var scale_factor := maxf(0.015, 1.0 - t * 0.96)
		voxel_visual.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * scale_factor), p))
	voxel_visual.visible = t < 1.0
	if t >= 1.0:
		velocity = Vector3.ZERO

func _build_initial_shape() -> void:
	var initial := _build_form_positions(0)
	for i in range(VOXEL_COUNT):
		source_positions.append(initial[i])
		target_positions.append(initial[i])
		scatter_positions.append(Vector3.ZERO)
		current_positions.append(initial[i])
		dissolve_offsets.append(Vector3.ZERO)
		voxel_visual.multimesh.set_instance_transform(i, Transform3D(Basis(), initial[i]))
	_apply_collision_for_current_form()

func _build_form_positions(form: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i in range(VOXEL_COUNT):
		var u := float(i) / float(VOXEL_COUNT)
		var p := Vector3.ZERO
		match form:
			0:
				p = _humanoid_point(i)
			1:
				var side := 8
				var x := float(i % side) - 3.5
				var y := float((i / side) % side) - 3.5
				var z := float((i / (side * side)) % 6) - 2.5
				p = Vector3(x * 0.19, y * 0.19 + 0.85, z * 0.19)
			2:
				var golden := PI * (3.0 - sqrt(5.0))
				var y_sphere := 1.0 - 2.0 * (u + 0.5 / VOXEL_COUNT)
				var radius := sqrt(maxf(0.0, 1.0 - y_sphere * y_sphere))
				var theta := golden * float(i)
				p = Vector3(cos(theta) * radius, y_sphere, sin(theta) * radius) * 0.86 + Vector3(0, 0.86, 0)
			3:
				var angle := u * TAU * 9.0
				var radius_puddle := 0.18 + 0.78 * sqrt(u)
				p = Vector3(cos(angle) * radius_puddle, 0.12 + float(i % 4) * 0.018, sin(angle) * radius_puddle)
			4:
				var layer := float(i % 16) / 15.0
				var ring := float(i / 16) / 24.0
				if i % 3 == 0:
					p = Vector3(cos(u * TAU) * 0.13, layer * 1.8 + 0.15, sin(u * TAU) * 0.13)
				else:
					var a := u * TAU * 13.0
					p = Vector3(cos(a) * (0.18 + ring), 0.65 + layer * 1.35, sin(a) * (0.18 + ring))
			5:
				var section := i % 3
				var local_i := float(i / 3) / float(VOXEL_COUNT / 3)
				if section == 0:
					p = Vector3((float(i % 12) - 5.5) * 0.12, 0.48, (float(i / 12 % 8) - 3.5) * 0.18)
				elif section == 1:
					p = Vector3((float(i % 10) - 4.5) * 0.12, 0.83, (float(i / 10 % 5) - 2.0) * 0.12)
				else:
					var wheel_side := -1.0 if i % 2 == 0 else 1.0
					p = Vector3(wheel_side * 0.62, 0.22, (local_i - 0.5) * 1.2)
		points.append(p)
	return points

func _humanoid_point(i: int) -> Vector3:
	var section := i % 6
	var n := float(i / 6)
	var y := 0.18 + float(int(n) % 16) * 0.125
	var angle := n * 2.399963
	var radius := 0.0
	match section:
		0, 1:
			radius = 0.19
			y = 0.2 + float(int(n) % 12) * 0.115
		2, 3:
			radius = 0.34
			y = 0.82 + float(int(n) % 8) * 0.105
		4:
			radius = 0.25
			y = 1.72 + float(int(n) % 6) * 0.09
		5:
			radius = 0.12
			y = 1.95 + float(int(n) % 5) * 0.075
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

func _sample_mesh_shape(object_root: Node3D) -> Array[Vector3]:
	var vertices: Array[Vector3] = []
	var meshes: Array[Node] = []
	_collect_mesh_nodes(object_root, meshes)
	for node in meshes:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface in range(mesh_node.mesh.get_surface_count()):
			var arrays: Array = mesh_node.mesh.surface_get_arrays(surface)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var surface_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in surface_vertices:
				vertices.append(global_transform.affine_inverse() * (mesh_node.global_transform * v))
	if vertices.size() < 3:
		return []
	var center: Vector3 = Vector3.ZERO
	for v in vertices:
		center += v
	center /= float(vertices.size())
	var max_extent: float = 0.001
	for v in vertices:
		var offset := v - center
		max_extent = maxf(max_extent, maxf(absf(offset.x), maxf(absf(offset.y), absf(offset.z))))
	var result: Array[Vector3] = []
	for i in range(VOXEL_COUNT):
		var vertex := vertices[(i * 37) % vertices.size()]
		var interior := center.lerp(vertex, 0.42 + float(i % 7) * 0.08)
		result.append((interior - center) * (1.35 / max_extent) + Vector3(0, 0.85, 0))
	return result

func _find_looked_at_mesh() -> MeshInstance3D:
	if camera == null:
		return null
	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var best: MeshInstance3D
	var best_score := INF
	var nodes: Array[Node] = []
	_collect_mesh_nodes(get_tree().current_scene, nodes)
	for node in nodes:
		if not node is MeshInstance3D:
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node == self or mesh_node.mesh == null or not mesh_node.is_visible_in_tree():
			continue
		if mesh_node == absorbed_object or (is_instance_valid(absorbed_object) and absorbed_object.is_ancestor_of(mesh_node)) or is_ancestor_of(mesh_node):
			continue
		if camera.is_position_behind(mesh_node.global_position):
			continue
		var distance_world := global_position.distance_to(mesh_node.global_position)
		if distance_world < 0.65 or distance_world > 8.0:
			continue
		var screen_pos := camera.unproject_position(mesh_node.global_position)
		var screen_distance := screen_pos.distance_to(screen_center)
		# Prioriza o objeto no centro da mira, mas penaliza objetos distantes.
		var score := screen_distance + distance_world * 7.0
		if screen_distance < 145.0 and score < best_score:
			best_score = score
			best = mesh_node
	return best

func _collect_mesh_nodes(node: Node, output: Array[Node]) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		output.append(node)
	for child in node.get_children():
		_collect_mesh_nodes(child, output)

func _copy_positions(source: Array[Vector3]) -> Array[Vector3]:
	var copy: Array[Vector3] = []
	for i in range(VOXEL_COUNT):
		copy.append(source[i] if i < source.size() else Vector3.ZERO)
	return copy

func _apply_collision_for_current_form() -> void:
	if collision_node == null:
		return
	if custom_object_active and not custom_object_positions.is_empty():
		var bounds: AABB = AABB(custom_object_positions[0], Vector3.ZERO)
		for point in custom_object_positions:
			bounds = bounds.expand(point)
		var custom_box := BoxShape3D.new()
		custom_box.size = Vector3(
			clampf(bounds.size.x, 0.42, 2.8),
			clampf(bounds.size.y, 0.42, 2.8),
			clampf(bounds.size.z, 0.42, 2.8)
		)
		collision_node.shape = custom_box
		collision_node.position = bounds.position + bounds.size * 0.5
		return
	match current_form:
		0:
			collision_node.shape = humanoid_collision
			collision_node.position = Vector3(0, 1.0, 0)
		1:
			var box := BoxShape3D.new()
			box.size = Vector3(1.45, 1.45, 1.45)
			collision_node.shape = box
			collision_node.position = Vector3(0, 0.78, 0)
		2:
			var sphere := SphereShape3D.new()
			sphere.radius = 0.86
			collision_node.shape = sphere
			collision_node.position = Vector3(0, 0.86, 0)
		3:
			var puddle := BoxShape3D.new()
			puddle.size = Vector3(1.5, 0.22, 1.5)
			collision_node.shape = puddle
			collision_node.position = Vector3(0, 0.15, 0)
		_:
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.35, 1.5, 1.35)
			collision_node.shape = shape
			collision_node.position = Vector3(0, 0.8, 0)

func _add_voxel_system() -> void:
	voxel_visual = MultiMeshInstance3D.new()
	voxel_visual.name = "VoxelBody"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL_SIZE
	mm.mesh = cube
	mm.instance_count = VOXEL_COUNT
	voxel_visual.multimesh = mm
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.roughness = 1.0
	material.metallic = 0.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	voxel_visual.material_override = material
	add_child(voxel_visual)
	# Paleta aplicada por instância para manter o visual leve no celular.
	_apply_skin_palette()

func _add_humanoid_collision() -> void:
	collision_node = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 2.0
	humanoid_collision = capsule
	collision_node.shape = capsule
	collision_node.position.y = 1.0
	add_child(collision_node)

func _add_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "IsometricCameraRig"
	camera_pivot.top_level = true
	camera_pivot.rotation_degrees = Vector3(-34.0, 45.0, 0.0)
	camera_pivot.global_position = global_position + Vector3(0.0, 1.8, 0.0)
	add_child(camera_pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 11.0
	arm.margin = 0.25
	camera_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 54.0
	arm.add_child(camera)

func rotate_camera(delta_position: Vector2) -> void:
	camera_pivot.rotation.y -= delta_position.x * CAMERA_SENSITIVITY
	camera_pivot.rotation.x = clampf(
		camera_pivot.rotation.x - delta_position.y * CAMERA_SENSITIVITY,
		deg_to_rad(-55.0), deg_to_rad(35.0)
	)

func _set_form_label() -> void:
	if not is_instance_valid(form_label):
		return
	var form_text: String = ""
	if custom_object_active:
		form_text = str(custom_object_name)
	else:
		form_text = str(form_names[current_form])
	form_label.text = "FORMA: " + form_text + "  |  SKIN: " + str(skin_names[skin_index])

func _smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
