extends CharacterBody3D

const WALK_SPEED := 6.0
const TURN_SPEED := 9.0
const GRAVITY := 18.0
const VOXEL_COUNT := 180
const VOXEL_SIZE := 0.19

var camera_pivot: Node3D
var character_parts: Array[MeshInstance3D] = []
var voxel_visual: MultiMeshInstance3D
var voxel_positions: Array[Vector3] = []
var target_positions: Array[Vector3] = []
var scatter_positions: Array[Vector3] = []
var source_positions: Array[Vector3] = []
var collision_node: CollisionShape3D
var collision_shape_humanoid: Shape3D
var current_form := 0
var morphing := false
var morph_progress := 1.0
var form_names := ["HUMANOIDE", "CUBO", "ESFERA", "POÇA"]
var form_label: Label

func _ready() -> void:
	_add_character_model()
	_add_voxel_system()
	_add_camera()
	_build_form_shapes()
	_update_form_label()

func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	input_dir = input_dir.normalized()
	if Input.is_action_just_pressed("morph"):
		cycle_form()
	var direction := Vector3(input_dir.x, 0.0, input_dir.y)
	if direction.length() > 0.01:
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, TURN_SPEED * delta)
		var speed := WALK_SPEED * (0.62 if current_form == 3 else 1.0)
		var move_direction := direction.rotated(Vector3.UP, camera_pivot.rotation.y)
		velocity.x = move_direction.x * speed
		velocity.z = move_direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED * 5.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _process(delta: float) -> void:
	if morphing:
		morph_progress = minf(morph_progress + delta * 1.8, 1.0)
		_update_voxel_transforms()
		if morph_progress >= 1.0:
			morphing = false
			voxel_visual.visible = current_form != 0
			for part in character_parts:
				part.visible = current_form == 0
			_apply_form_collision()

func cycle_form() -> void:
	if morphing:
		return
	var next_form := (current_form + 1) % form_names.size()
	_begin_morph(current_form, next_form)
	current_form = next_form

func _begin_morph(from_form: int, to_form: int) -> void:
	morphing = true
	morph_progress = 0.0
	voxel_visual.visible = true
	for part in character_parts:
		part.visible = false
	for i in range(VOXEL_COUNT):
		source_positions[i] = _form_position(i, from_form)
		scatter_positions[i] = Vector3(
			sin(float(i) * 12.9898) * (1.7 + float(i % 5) * 0.12),
			0.7 + absf(cos(float(i) * 7.13)) * 2.4,
			cos(float(i) * 5.731) * (1.7 + float(i % 7) * 0.1)
		)
		target_positions[i] = _form_position(i, to_form)
	_update_form_label()
	_update_voxel_transforms()

func _update_voxel_transforms() -> void:
	if not is_instance_valid(voxel_visual) or voxel_visual.multimesh == null:
		return
	var mm := voxel_visual.multimesh
	var t := clampf(morph_progress, 0.0, 1.0)
	for i in range(VOXEL_COUNT):
		var p: Vector3
		if t < 0.42:
			p = source_positions[i].lerp(scatter_positions[i], _ease(t / 0.42))
		else:
			p = scatter_positions[i].lerp(target_positions[i], _ease((t - 0.42) / 0.58))
		var scale_factor := 0.68 if current_form == 3 else 1.0
		if current_form == 0:
			scale_factor = maxf(0.001, 1.0 - t)
		var transform := Transform3D(Basis().scaled(Vector3.ONE * scale_factor), p)
		mm.set_instance_transform(i, transform)

func _apply_form_collision() -> void:
	if not is_instance_valid(collision_node):
		return
	match current_form:
		0:
			collision_node.shape = collision_shape_humanoid
			collision_node.position = Vector3(0, 1.0, 0)
		1:
			var box := BoxShape3D.new()
			box.size = Vector3(1.35, 1.35, 1.35)
			collision_node.shape = box
			collision_node.position = Vector3(0, 0.72, 0)
		2:
			var sphere := SphereShape3D.new()
			sphere.radius = 0.82
			collision_node.shape = sphere
			collision_node.position = Vector3(0, 0.82, 0)
		3:
			var puddle := BoxShape3D.new()
			puddle.size = Vector3(1.5, 0.24, 1.5)
			collision_node.shape = puddle
			collision_node.position = Vector3(0, 0.16, 0)

func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

func _build_form_shapes() -> void:
	for i in range(VOXEL_COUNT):
		voxel_positions.append(_form_position(i, 0))
		target_positions.append(_form_position(i, 0))
		scatter_positions.append(Vector3.ZERO)
		source_positions.append(_form_position(i, 0))
	_update_voxel_transforms()

func _form_position(index: int, form: int) -> Vector3:
	var x := float(index % 6) - 2.5
	var y := float((index / 6) % 10)
	var z := float((index / 60) % 3) - 1.0
	var p := Vector3(x * VOXEL_SIZE, y * VOXEL_SIZE + 0.12, z * VOXEL_SIZE)
	if form == 0:
		if y < 3.0:
			p.x *= 1.35
		elif y > 7.0:
			p.x *= 0.65
			p.y += 0.35
	elif form == 1:
		p = Vector3(x * 0.25, y * 0.25 + 0.15, z * 0.25)
	elif form == 2:
		var v := Vector3(x, y - 4.5, z * 2.0)
		p = v.normalized() * 0.78 if v.length() > 0.01 else Vector3.ZERO
		p.y += 0.82
	else:
		p = Vector3(x * 0.31, 0.12 + float(y % 3) * 0.045, z * 0.35)
	return p

func _add_voxel_system() -> void:
	voxel_visual = MultiMeshInstance3D.new()
	voxel_visual.name = "VoxelSwarm"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL_SIZE
	mm.mesh = cube
	mm.instance_count = VOXEL_COUNT
	voxel_visual.multimesh = mm
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.96, 0.48, 0.16)
	material.metallic = 0.05
	material.roughness = 0.55
	voxel_visual.material_override = material
	voxel_visual.visible = false
	add_child(voxel_visual)

func _add_character_model() -> void:
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.55
	body_mesh.mesh = capsule
	body_mesh.position.y = 1.0
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.95, 0.48, 0.18)
	body_mesh.material_override = body_material
	add_child(body_mesh)
	character_parts.append(body_mesh)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.38
	head_mesh.height = 0.76
	head.mesh = head_mesh
	head.position = Vector3(0, 2.0, 0)
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color(1.0, 0.72, 0.48)
	head.material_override = head_material
	add_child(head)
	character_parts.append(head)

	var face := MeshInstance3D.new()
	var face_mesh := SphereMesh.new()
	face_mesh.radius = 0.07
	face_mesh.height = 0.14
	face.mesh = face_mesh
	face.position = Vector3(0.14, 2.04, -0.32)
	var face_material := StandardMaterial3D.new()
	face_material.albedo_color = Color(0.08, 0.05, 0.04)
	face.material_override = face_material
	add_child(face)
	character_parts.append(face)

	collision_node = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.9
	collision_shape_humanoid = shape
	collision_node.shape = shape
	collision_node.position.y = 1.0
	add_child(collision_node)

func _add_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.6
	add_child(camera_pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 5.5
	arm.rotation_degrees.x = -12.0
	camera_pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.current = true
	arm.add_child(camera)

func _update_form_label() -> void:
	if is_instance_valid(form_label):
		form_label.text = "FORMA: " + form_names[current_form]
