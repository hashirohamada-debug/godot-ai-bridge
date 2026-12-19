extends CharacterBody3D
## Controlador Android inspirado na locomoção arcade de Gorilla Tag.
## Dois analógicos: esquerdo move, direito olha. Física com aceleração, inércia e salto.

const MOVE_SPEED := 8.2
const SPRINT_SPEED := 11.5
const GROUND_ACCEL := 24.0
const AIR_ACCEL := 8.0
const GROUND_FRICTION := 13.0
const AIR_FRICTION := 1.2
const JUMP_VELOCITY := 7.0
const GRAVITY := 19.0
const LOOK_SENSITIVITY := 0.0028

var camera_pivot: Node3D
var camera: Camera3D
var body_visual: Node3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var animation_time := 0.0
var locomotion_blend := 0.0
var was_on_floor := false
var landing_bounce := 0.0
var yaw := 0.0
var pitch := -0.10
var growth_level := 1
var skin_index := 0
var skin_names := ["GORILA", "MUSGO", "GELO", "LAVA", "ROXO", "DOURADO"]
var form_names := ["GORILA", "GORILA", "GORILA", "GORILA", "GORILA", "GORILA"]
var current_form := 0
var form_label: Label
var morphing := false
var dissolved := false
var custom_object_active := false
var custom_object_name := ""

func _ready() -> void:
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	safe_margin = 0.035
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	_build_collision()
	_build_camera()
	_build_gorilla_arms()
	_build_body()
	_apply_skin_palette()

func _physics_process(delta: float) -> void:
	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).limit_length(1.0)
	var forward := -camera_pivot.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := camera_pivot.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var direction := (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else MOVE_SPEED
	var target := direction * target_speed
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	if direction.length_squared() > 0.001:
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)
	else:
		var friction := GROUND_FRICTION if is_on_floor() else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
	else:
		velocity.y = -0.35
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		landing_bounce = 0.22
	was_on_floor = is_on_floor()
	landing_bounce = maxf(0.0, landing_bounce - delta)
	_update_arm_animation(delta, input_vector)

func _process(delta: float) -> void:
	animation_time += delta

func _build_collision() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.88
	add_child(collision)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "FirstPersonCameraRig"
	camera_pivot.position = Vector3(0.0, 1.52, 0.0)
	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 82.0
	camera.near = 0.06
	camera.far = 260.0
	camera_pivot.add_child(camera)

func _build_gorilla_arms() -> void:
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.105
	arm_mesh.height = 0.82
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.16
	hand_mesh.height = 0.25
	var arm_material := _make_material(Color(0.30, 0.20, 0.14))
	var hand_material := _make_material(Color(0.40, 0.29, 0.21))
	left_arm = MeshInstance3D.new()
	left_arm.mesh = arm_mesh
	left_arm.material_override = arm_material
	left_arm.position = Vector3(-0.34, -0.35, -0.48)
	left_arm.rotation.z = deg_to_rad(22.0)
	camera_pivot.add_child(left_arm)
	right_arm = MeshInstance3D.new()
	right_arm.mesh = arm_mesh
	right_arm.material_override = arm_material
	right_arm.position = Vector3(0.34, -0.35, -0.48)
	right_arm.rotation.z = deg_to_rad(-22.0)
	camera_pivot.add_child(right_arm)
	left_hand = MeshInstance3D.new()
	left_hand.mesh = hand_mesh
	left_hand.material_override = hand_material
	left_hand.position = Vector3(-0.47, -0.63, -0.72)
	camera_pivot.add_child(left_hand)
	right_hand = MeshInstance3D.new()
	right_hand.mesh = hand_mesh
	right_hand.material_override = hand_material
	right_hand.position = Vector3(0.47, -0.63, -0.72)
	camera_pivot.add_child(right_hand)

func _build_body() -> void:
	body_visual = Node3D.new()
	body_visual.name = "GorillaAvatar"
	add_child(body_visual)
	var fur := _make_material(Color(0.30, 0.20, 0.14))
	var dark := _make_material(Color(0.12, 0.075, 0.055))
	var belly := _make_material(Color(0.52, 0.39, 0.29))
	_add_sphere(body_visual, Vector3(0, 0.88, 0), Vector3(0.57, 0.67, 0.43), fur)
	_add_sphere(body_visual, Vector3(0, 1.72, -0.02), Vector3(0.39, 0.39, 0.36), fur)
	_add_sphere(body_visual, Vector3(0, 1.62, -0.34), Vector3(0.28, 0.19, 0.10), belly)
	_add_sphere(body_visual, Vector3(-0.15, 1.78, -0.34), Vector3(0.055, 0.06, 0.035), dark)
	_add_sphere(body_visual, Vector3(0.15, 1.78, -0.34), Vector3(0.055, 0.06, 0.035), dark)
	# O corpo fica atrás da câmera em primeira pessoa; mãos e braços permanecem visíveis.
	body_visual.visible = false

func _add_sphere(parent: Node3D, pos: Vector3, scale_value: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	mesh_node.mesh = sphere
	mesh_node.position = pos
	mesh_node.scale = scale_value * 2.0
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	material.metallic = 0.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return material

func _update_arm_animation(delta: float, input_vector: Vector2) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var target_blend := clampf(speed / MOVE_SPEED, 0.0, 1.0)
	locomotion_blend = move_toward(locomotion_blend, target_blend, delta * 5.0)
	var phase := animation_time * (3.2 + speed * 1.1)
	var swing := sin(phase) * 0.16 * locomotion_blend
	var bounce := absf(cos(phase)) * 0.045 * locomotion_blend
	if landing_bounce > 0.0:
		bounce += landing_bounce * 0.28
	left_arm.position.y = -0.35 + swing
	right_arm.position.y = -0.35 - swing
	left_hand.position.y = -0.63 + swing * 1.3 + bounce
	right_hand.position.y = -0.63 - swing * 1.3 + bounce
	left_arm.rotation.x = -swing * 0.8
	right_arm.rotation.x = swing * 0.8

func rotate_camera(delta_position: Vector2) -> void:
	yaw -= delta_position.x * LOOK_SENSITIVITY
	pitch = clampf(pitch - delta_position.y * LOOK_SENSITIVITY, deg_to_rad(-78.0), deg_to_rad(72.0))
	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

func set_growth_level(level: int) -> void:
	growth_level = maxi(1, level)

func cycle_skin() -> void:
	skin_index = (skin_index + 1) % skin_names.size()
	_apply_skin_palette()
	_set_form_label()

func _apply_skin_palette() -> void:
	var colors := [Color(0.30,0.20,0.14), Color(0.18,0.34,0.16), Color(0.48,0.72,0.82), Color(0.68,0.19,0.08), Color(0.34,0.20,0.52), Color(0.68,0.48,0.12)]
	var fur: Color = colors[skin_index] as Color
	for arm in [left_arm, right_arm]:
		if is_instance_valid(arm):
			arm.material_override = _make_material(fur)
	for hand in [left_hand, right_hand]:
		if is_instance_valid(hand):
			hand.material_override = _make_material(fur.lightened(0.12))

func cycle_form() -> void:
	cycle_skin()

func transform_into_looked_at_object() -> bool:
	return false

func play_absorb_feedback() -> void:
	landing_bounce = 0.16

func toggle_dissolve() -> void:
	pass

func _set_form_label() -> void:
	if is_instance_valid(form_label):
		form_label.text = "GORILA  |  " + skin_names[skin_index]

func _smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
