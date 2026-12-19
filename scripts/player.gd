extends CharacterBody3D

# Voxel morph controller: all visible body parts are instances of one cube mesh.
const VOXEL_COUNT := 384
const VOXEL_SIZE := 0.13
const WALK_SPEED := 6.8
const RUN_SPEED := 9.2
const JUMP_VELOCITY := 7.2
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
var growth_level := 1
var skin_names := ["NÚCLEO", "ESPECTRO", "BIOFERRO", "INFERNO", "GELO", "OURO"]
var animation_time := 0.0
var locomotion_blend := 0.0
var was_on_floor := true
var landing_time := 0.0
var speed_trail_nodes: Array[MeshInstance3D] = []
var speed_trail_life: Array[float] = []
var speed_trail_drift: Array[Vector3] = []
var speed_trail_cursor := 0
var speed_trail_spawn_timer := 0.0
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
	_create_speed_trail()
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
	if not InputMap.has_action("sprint"):
		InputMap.add_action("sprint")
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	var sprinting: bool = Input.is_action_pressed("sprint")
	var active_speed: float = 36.0 if sprinting else WALK_SPEED
	match current_form:
		1: active_speed = 4.6 # Cubo: pesado e estável.
		2: active_speed = 8.2 # Esfera: deslocamento rápido.
		3: active_speed = 5.6 # Poça: baixo perfil.
		4: active_speed = 4.0 # Árvore: forma resistente.
		5: active_speed = 10.0 # Veículo: maior velocidade.
	if sprinting:
		active_speed = 36.0
	if custom_object_active:
		active_speed = 6.0 if not sprinting else 28.0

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
	elif Input.is_action_just_pressed("jump") and current_form == 0 and not morphing and not dissolved:
		velocity.y = JUMP_VELOCITY
	else:
		velocity.y = 0.0
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		landing_time = 0.18
	was_on_floor = is_on_floor()
	landing_time = maxf(0.0, landing_time - delta)
	# Câmera isométrica independente da rotação do personagem.
	if is_instance_valid(camera_pivot):
		camera_pivot.global_position = global_position + Vector3(0.0, 1.8, 0.0)

func _process(delta: float) -> void:
	animation_time += delta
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
	else:
		_update_locomotion_animation(delta)
	_update_speed_trail(delta)

func play_absorb_feedback() -> void:
	if morphing or dissolved:
		return
	_start_morph(_copy_positions(current_positions), _copy_positions(current_positions))

func set_growth_level(level: int) -> void:
	growth_level = maxi(1, level)
	var growth_scale := minf(1.0 + float(growth_level - 1) * 0.075, 2.25)
	if is_instance_valid(voxel_visual):
		voxel_visual.scale = Vector3.ONE * growth_scale
	if is_instance_valid(collision_node):
		collision_node.scale = Vector3.ONE * growth_scale
	if is_instance_valid(camera_pivot):
		var arm := camera_pivot.get_child(0) as SpringArm3D
		if arm != null:
			arm.spring_length = 17.0 + float(growth_level - 1) * 0.55
	_set_form_label()

func cycle_skin() -> void:
	skin_index = (skin_index + 1) % skin_names.size()
	_apply_skin_palette()
	_set_form_label()

func _apply_skin_palette() -> void:
	if voxel_visual == null or voxel_visual.multimesh == null:
		return
	var mm := voxel_visual.multimesh
	var base := Color(0.075, 0.105, 0.14)
	var glow := Color(0.08, 0.72, 0.82)
	var accent := Color(1.0, 0.48, 0.12)
	match skin_index:
		0: # NÚCLEO
			base = Color(0.075, 0.105, 0.14)
			glow = Color(0.08, 0.72, 0.82)
			accent = Color(1.0, 0.48, 0.12)
		1: # ESPECTRO
			base = Color(0.19, 0.16, 0.28)
			glow = Color(0.62, 0.32, 1.0)
			accent = Color(1.0, 0.20, 0.67)
		2: # BIOFERRO
			base = Color(0.09, 0.19, 0.14)
			glow = Color(0.12, 0.78, 0.48)
			accent = Color(0.86, 0.42, 0.18)
		3: # INFERNO
			base = Color(0.20, 0.045, 0.035)
			glow = Color(1.0, 0.18, 0.035)
			accent = Color(1.0, 0.68, 0.08)
		4: # GELO
			base = Color(0.10, 0.22, 0.32)
			glow = Color(0.35, 0.86, 1.0)
			accent = Color(0.82, 0.97, 1.0)
		5: # OURO
			base = Color(0.25, 0.17, 0.045)
			glow = Color(1.0, 0.72, 0.12)
			accent = Color(1.0, 0.94, 0.55)
	for i in range(VOXEL_COUNT):
		var part := i % 6
		var color := base
		if part == 3 or part == 4 or part == 5:
			color = glow if i % 4 != 0 else accent
		if i % 11 == 0:
			color = color.lightened(0.22)
		mm.set_instance_color(i, color)

func _create_speed_trail() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3(0.18, 0.18, 0.18)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.78, 1.0, 0.9)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.55, 1.0)
	material.emission_energy_multiplier = 1.8
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(36):
		var block := MeshInstance3D.new()
		block.name = "SuperSpeedTrail_%02d" % i
		block.mesh = cube
		block.material_override = material
		block.visible = false
		add_child(block)
		speed_trail_nodes.append(block)
		speed_trail_life.append(0.0)
		speed_trail_drift.append(Vector3.ZERO)

func _update_speed_trail(delta: float) -> void:
	var sprinting := Input.is_action_pressed("sprint")
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	for i in range(speed_trail_nodes.size()):
		if speed_trail_life[i] > 0.0:
			speed_trail_life[i] = maxf(0.0, speed_trail_life[i] - delta)
			var block := speed_trail_nodes[i]
			block.global_position += speed_trail_drift[i] * delta
			var fade := speed_trail_life[i] / 0.58
			block.scale = Vector3.ONE * (0.18 + fade * 0.72)
			block.visible = speed_trail_life[i] > 0.0
	if not sprinting or horizontal_speed < 7.0 or morphing or dissolved:
		speed_trail_spawn_timer = 0.0
		return
	speed_trail_spawn_timer -= delta
	if speed_trail_spawn_timer > 0.0:
		return
	speed_trail_spawn_timer = 0.025
	var index := speed_trail_cursor
	speed_trail_cursor = (speed_trail_cursor + 1) % speed_trail_nodes.size()
	var block := speed_trail_nodes[index]
	var behind := global_transform.basis.z.normalized()
	var side := global_transform.basis.x.normalized() * randf_range(-0.75, 0.75)
	block.global_position = global_position + behind * randf_range(0.9, 2.4) + side + Vector3.UP * randf_range(0.12, 1.5)
	block.scale = Vector3.ONE * randf_range(0.65, 1.35)
	block.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	block.visible = true
	speed_trail_life[index] = 0.58
	speed_trail_drift[index] = behind * randf_range(10.0, 16.0) + Vector3.UP * randf_range(0.3, 1.4)

func _update_locomotion_animation(delta: float) -> void:
	if voxel_visual == null or voxel_visual.multimesh == null or current_form != 0 or custom_object_active or morphing or dissolved:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var target_blend := clampf(horizontal_speed / RUN_SPEED, 0.0, 1.0)
	locomotion_blend = move_toward(locomotion_blend, target_blend, delta * 5.5)
	var moving := locomotion_blend > 0.025
	var sprint_boost := 1.0 if not Input.is_action_pressed("sprint") else 2.6
	var run_phase := animation_time * lerpf(2.2, 13.5, locomotion_blend) * sprint_boost
	var bob := absf(sin(run_phase * 2.0)) * (0.075 + (0.11 if sprint_boost > 1.0 else 0.0)) * locomotion_blend
	var idle_breath := sin(animation_time * 2.0) * 0.018
	var landing_squash := (landing_time / 0.18) * 0.10
	var sprint_lean := 0.0
	if Input.is_action_pressed("sprint") and horizontal_speed > 3.0:
		sprint_lean = 0.10
	for i in range(VOXEL_COUNT):
		var base_position := target_positions[i]
		var section := i % 6
		var offset := Vector3.ZERO
		if section == 0:
			offset.z = sin(run_phase) * 0.19 * locomotion_blend
			offset.y = maxf(0.0, cos(run_phase)) * 0.07 * locomotion_blend
		elif section == 1:
			offset.z = -sin(run_phase) * 0.19 * locomotion_blend
			offset.y = maxf(0.0, -cos(run_phase)) * 0.07 * locomotion_blend
		elif section == 2 or section == 3:
			offset.y = idle_breath + bob
			if moving:
				offset.z = sin(run_phase + PI) * 0.075 * locomotion_blend
		elif section == 4 or section == 5:
			offset.y = idle_breath * 1.4 + bob
		var p := base_position + offset
		if sprint_lean > 0.0 and section >= 2:
			p.z += sprint_lean * (p.y / 2.0)
		var scale_y := 1.0 - landing_squash
		var transform := Transform3D(Basis().scaled(Vector3(1.0, scale_y, 1.0)), p)
		voxel_visual.multimesh.set_instance_transform(i, transform)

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
	var angle := n * 2.399963
	var y := 0.0
	var radius := 0.0
	var side := -1.0 if int(n) % 2 == 0 else 1.0
	match section:
		0: # Perna esquerda
			y = 0.18 + float(int(n) % 12) * 0.105
			radius = 0.105
			return Vector3(-0.17 + cos(angle) * radius, y, sin(angle) * radius)
		1: # Perna direita
			y = 0.18 + float(int(n) % 12) * 0.105
			radius = 0.105
			return Vector3(0.17 + cos(angle) * radius, y, sin(angle) * radius)
		2: # Tronco
			y = 0.82 + float(int(n) % 9) * 0.105
			radius = 0.30
			return Vector3(cos(angle) * radius, y, sin(angle) * radius * 0.72)
		3: # Braços
			y = 0.78 + float(int(n) % 10) * 0.105
			radius = 0.11
			return Vector3(side * (0.36 + radius * cos(angle)), y, radius * sin(angle))
		4: # Cabeça
			y = 1.72 + float(int(n) % 7) * 0.075
			radius = 0.22
			return Vector3(cos(angle) * radius, y, sin(angle) * radius)
		5: # Peitoral e detalhes luminosos
			y = 1.0 + float(int(n) % 7) * 0.09
			radius = 0.16
			return Vector3(cos(angle) * radius, y, sin(angle) * radius * 0.8)
	return Vector3.ZERO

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
	material.roughness = 0.58
	material.metallic = 0.18
	material.emission_enabled = true
	material.emission = Color(0.20, 0.28, 0.34)
	material.emission_energy_multiplier = 0.38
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
	form_label.text = "NÍVEL " + str(growth_level) + "  |  " + form_text + "  |  " + str(skin_names[skin_index])

func _smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
