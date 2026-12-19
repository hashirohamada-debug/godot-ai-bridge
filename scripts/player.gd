extends CharacterBody3D

const WALK_SPEED := 6.0
const TURN_SPEED := 9.0
const GRAVITY := 18.0

var camera_pivot: Node3D

func _ready() -> void:
	_add_character_model()
	_add_camera()

func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	input_dir = input_dir.normalized()
	var direction := Vector3(input_dir.x, 0.0, input_dir.y)
	if direction.length() > 0.01:
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, TURN_SPEED * delta)
		velocity.x = direction.x * WALK_SPEED
		velocity.z = direction.z * WALK_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED * 5.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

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

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.9
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)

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
	camera.position = Vector3(0, 0, 0)
	arm.add_child(camera)
