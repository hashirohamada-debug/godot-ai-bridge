extends CharacterBody3D

signal tagged

@export var walk_acceleration: float = 25.0
@export var max_speed: float = 9.5
@export var jump_impulse: float = 7.0
@export var gravity_strength: float = 19.0

var left_hand_input := Vector2.ZERO
var right_hand_input := Vector2.ZERO
var jump_requested := false
var look_yaw := 0.0
var look_pitch := 0.0
var camera: Camera3D
var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var hand_material: StandardMaterial3D
var move_direction := Vector3.ZERO
var is_tagged := false

func _ready() -> void:
	_build_avatar()

func _build_avatar() -> void:
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.55
	capsule.shape = shape
	capsule.position.y = 0.78
	add_child(capsule)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.43
	torso_mesh.height = 1.15
	torso.mesh = torso_mesh
	torso.position.y = 0.78
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.32, 0.19, 0.12)
	fur.roughness = 1.0
	torso.material_override = fur
	add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.36
	head_mesh.height = 0.72
	head.mesh = head_mesh
	head.position = Vector3(0, 1.52, -0.02)
	head.material_override = fur
	add_child(head)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.48, 0.04)
	camera.current = true
	camera.fov = 78.0
	camera.rotation.x = deg_to_rad(-14.0)
	add_child(camera)

	hand_material = StandardMaterial3D.new()
	hand_material.albedo_color = Color(0.42, 0.26, 0.17)
	hand_material.roughness = 0.9
	left_hand = _make_hand("LeftHand")
	right_hand = _make_hand("RightHand")
	left_arm = _make_arm("LeftArm")
	right_arm = _make_arm("RightArm")

func _make_hand(hand_name: String) -> MeshInstance3D:
	var hand := MeshInstance3D.new()
	hand.name = hand_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	hand.mesh = mesh
	hand.material_override = hand_material
	camera.add_child(hand)
	return hand

func _make_arm(arm_name: String) -> MeshInstance3D:
	var arm := MeshInstance3D.new()
	arm.name = arm_name
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.105
	mesh.height = 0.7
	arm.mesh = mesh
	arm.material_override = hand_material
	camera.add_child(arm)
	return arm

func set_hand_inputs(left: Vector2, right: Vector2) -> void:
	left_hand_input = left.limit_length(1.0)
	right_hand_input = right.limit_length(1.0)

func add_look_input(delta: Vector2) -> void:
	look_yaw -= delta.x * 0.004
	look_pitch = clampf(look_pitch - delta.y * 0.004, -1.05, 1.05)
	rotation.y = look_yaw
	camera.rotation.x = look_pitch

func request_jump() -> void:
	jump_requested = true

func _physics_process(delta: float) -> void:
	var combined := (left_hand_input + right_hand_input) * 0.5
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var push_direction := (right * combined.x + forward * -combined.y)
	if push_direction.length_squared() > 1.0:
		push_direction = push_direction.normalized()
	var target_horizontal := push_direction * max_speed
	velocity.x = move_toward(velocity.x, target_horizontal.x, walk_acceleration * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, walk_acceleration * delta)

	if is_on_floor():
		if jump_requested:
			velocity.y = jump_impulse
		else:
			velocity.y = -0.15
	else:
		velocity.y -= gravity_strength * delta
	jump_requested = false
	move_and_slide()
	_update_hands(delta)

func _update_hands(_delta: float) -> void:
	var left_offset := Vector3(-0.43 + left_hand_input.x * 0.27, -0.38 - left_hand_input.y * 0.22, -0.68)
	var right_offset := Vector3(0.43 + right_hand_input.x * 0.27, -0.38 - right_hand_input.y * 0.22, -0.68)
	left_hand.position = left_offset
	right_hand.position = right_offset
	left_arm.position = (Vector3(-0.30, -0.16, -0.28) + left_offset) * 0.5
	right_arm.position = (Vector3(0.30, -0.16, -0.28) + right_offset) * 0.5
	left_arm.rotation.x = -0.35 + left_hand_input.y * 0.45
	right_arm.rotation.x = -0.35 + right_hand_input.y * 0.45

func mark_tagged() -> void:
	if is_tagged:
		return
	is_tagged = true
	tagged.emit()
