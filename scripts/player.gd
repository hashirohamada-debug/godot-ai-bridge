extends CharacterBody3D
## Criatura simbionte original para arena .io 3D: câmera elevada fixa, movimento em arena e metamorfose.

const MOVE_SPEED := 7.4
const SPRINT_SPEED := 12.0
const GROUND_ACCEL := 25.0
const AIR_ACCEL := 8.5
const GROUND_FRICTION := 15.0
const AIR_FRICTION := 1.0
const JUMP_VELOCITY := 7.2
const GRAVITY := 19.0
const CAMERA_HEIGHT := 27.0
const CAMERA_OFFSET := 18.0
const CAMERA_ORTHO_SIZE := 42.0
const LOOK_SENSITIVITY := 0.004

var camera_pivot: Node3D
var camera: Camera3D
var body_visual: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var head_pivot: Node3D
var jaw_mesh: MeshInstance3D
var jaw_base_scale := Vector3.ONE
var animation_state: StringName = &"idle"
var action_pulse := 0.0
var animation_time := 0.0
var locomotion_blend := 0.0
var was_on_floor := false
var landing_bounce := 0.0
var yaw := 0.0
var pitch := -0.16
var growth_level := 1
var skin_index := 0
var skin_names := ["ABISSAL", "ESPORO", "GLACIAL", "MAGMA", "VAZIO", "ÁUREO"]
var form_names := ["BASE", "TITÃ", "ÁGIL", "CRISTAL", "ENERGIA"]
var current_form := 0
var form_label: Label
var morphing := false
var dissolved := false
var dissolve_amount := 0.0
var custom_object_active := false
var custom_object_name := ""
var base_scale := Vector3.ONE
var morph_scale := Vector3.ONE
var fur_material: StandardMaterial3D
var accent_material: StandardMaterial3D
var dark_material: StandardMaterial3D
var light_material: StandardMaterial3D
var eye_material: StandardMaterial3D
var organic_skin_texture: NoiseTexture2D
var torso_base_scale := Vector3.ONE
var skin_accessories: Array[Node3D] = []
var animated_tentacle_roots: Array[Node3D] = []
var skin_palette: Array[Color] = [Color("#080d16"), Color("#102b20"), Color("#102b42"), Color("#32100f"), Color("#1d1231"), Color("#3b2a0d")]
var skin_accent_palette: Array[Color] = [Color("#48b7d0"), Color("#9de66b"), Color("#7be8ff"), Color("#ff4c27"), Color("#c16aff"), Color("#ffd36a")]

func _ready() -> void:
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	safe_margin = 0.035
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	_build_collision()
	_build_camera()
	_build_character()
	_apply_skin_palette()

func _physics_process(delta: float) -> void:
	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).limit_length(1.0)
	var forward := Vector3(0.0, 0.0, -1.0)
	var right := Vector3(1.0, 0.0, 0.0)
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
		landing_bounce = 0.24
	was_on_floor = is_on_floor()
	landing_bounce = maxf(0.0, landing_bounce - delta)
	_animate_character(delta, input_vector)

func _process(delta: float) -> void:
	animation_time += delta
	if is_instance_valid(camera_pivot):
		camera_pivot.position = camera_pivot.position.lerp(Vector3.ZERO, minf(delta * 8.0, 1.0))
		camera.size = lerpf(camera.size, clampf(CAMERA_ORTHO_SIZE + float(growth_level - 1) * 1.15, CAMERA_ORTHO_SIZE, 54.0), delta * 2.0)
	if is_instance_valid(body_visual):
		var target_alpha: float = 0.0 if dissolved else 1.0
		dissolve_amount = move_toward(dissolve_amount, target_alpha, delta * 2.8)
		_set_character_alpha(dissolve_amount)

func _build_collision() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.78
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.91
	add_child(collision)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "IOArenaFollowRig"
	camera_pivot.position = Vector3.ZERO
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "IOArenaCamera"
	camera.position = Vector3(0.0, CAMERA_HEIGHT, CAMERA_OFFSET)
	camera.rotation.x = -0.98
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_ORTHO_SIZE
	camera.current = true
	camera.near = 0.08
	camera.far = 240.0
	camera_pivot.add_child(camera)

func _build_character() -> void:
	body_visual = Node3D.new()
	body_visual.name = "VENOMOID_SYMBIOTE"
	add_child(body_visual)

	fur_material = _make_material(Color("#090d13"))
	organic_skin_texture = _make_organic_skin_texture()
	fur_material.albedo_texture = organic_skin_texture
	fur_material.uv1_scale = Vector3(2.4, 2.4, 2.4)
	accent_material = _make_material(Color("#b8f4ed"))
	dark_material = _make_material(Color("#020408"))
	light_material = _make_material(Color("#d8fff9"))
	eye_material = _make_material(Color("#f5ffff"))

	# Silhueta de simbionte: tronco em gota, cabeça fundida e superfície orgânica.
	torso = _add_sphere(body_visual, Vector3(0.0, 1.02, 0.02), Vector3(0.66, 0.83, 0.48), fur_material)
	torso_base_scale = torso.scale
	var chest := _add_sphere(body_visual, Vector3(0.0, 1.20, -0.20), Vector3(0.54, 0.53, 0.34), fur_material)
	head_pivot = Node3D.new()
	head_pivot.name = "HeadRig"
	head_pivot.position = Vector3(0.0, 1.72, -0.015)
	body_visual.add_child(head_pivot)
	head = _add_sphere(head_pivot, Vector3(0.0, 0.19, 0.0), Vector3(0.56, 0.58, 0.48), fur_material)
	jaw_mesh = _add_sphere(body_visual, Vector3(0.0, 1.62, -0.30), Vector3(0.43, 0.29, 0.30), fur_material)
	jaw_base_scale = jaw_mesh.scale

	# Olhos brancos alongados e inclinados, sem pupilas humanas.
	for side in [-1.0, 1.0]:
		var socket := _add_sphere(body_visual, Vector3(side * 0.235, 1.99, -0.405), Vector3(0.255, 0.145, 0.075), dark_material)
		socket.rotation.z = side * -0.30
		var eye := _add_sphere(body_visual, Vector3(side * 0.235, 2.005, -0.465), Vector3(0.215, 0.095, 0.065), eye_material)
		eye.rotation.z = side * -0.30

	# Boca negra larga com dentes pequenos e irregulares.
	_add_sphere(body_visual, Vector3(0.0, 1.65, -0.565), Vector3(0.31, 0.095, 0.045), dark_material)
	for i in range(5):
		var tooth := MeshInstance3D.new()
		var tooth_mesh := CylinderMesh.new()
		tooth_mesh.bottom_radius = 0.045
		tooth_mesh.top_radius = 0.002
		tooth_mesh.height = 0.105
		tooth.mesh = tooth_mesh
		tooth.position = Vector3(-0.22 + float(i) * 0.11, 1.69, -0.60)
		tooth.rotation.x = PI
		tooth.material_override = eye_material
		body_visual.add_child(tooth)

	# Braços longos e moles; mãos fundidas em garras arredondadas.
	# Articulações reais de pivô: membros rodam nos ombros e quadris.
	left_arm_pivot = Node3D.new()
	left_arm_pivot.name = "LeftShoulder"
	left_arm_pivot.position = Vector3(-0.56, 1.48, 0.0)
	body_visual.add_child(left_arm_pivot)
	right_arm_pivot = Node3D.new()
	right_arm_pivot.name = "RightShoulder"
	right_arm_pivot.position = Vector3(0.56, 1.48, 0.0)
	body_visual.add_child(right_arm_pivot)
	left_arm = _add_capsule(left_arm_pivot, Vector3(-0.10, -0.48, 0.0), 0.22, 1.18, fur_material)
	right_arm = _add_capsule(right_arm_pivot, Vector3(0.10, -0.48, 0.0), 0.22, 1.18, fur_material)
	_add_sphere(left_arm_pivot, Vector3(-0.13, -1.02, -0.08), Vector3(0.24, 0.22, 0.23), fur_material)
	_add_sphere(right_arm_pivot, Vector3(0.13, -1.02, -0.08), Vector3(0.24, 0.22, 0.23), fur_material)
	left_leg_pivot = Node3D.new()
	left_leg_pivot.name = "LeftHip"
	left_leg_pivot.position = Vector3(-0.24, 0.58, 0.02)
	body_visual.add_child(left_leg_pivot)
	right_leg_pivot = Node3D.new()
	right_leg_pivot.name = "RightHip"
	right_leg_pivot.position = Vector3(0.24, 0.58, 0.02)
	body_visual.add_child(right_leg_pivot)
	left_leg = _add_capsule(left_leg_pivot, Vector3(0.0, -0.28, 0.0), 0.20, 0.70, fur_material)
	right_leg = _add_capsule(right_leg_pivot, Vector3(0.0, -0.28, 0.0), 0.20, 0.70, fur_material)
	_add_sphere(left_leg_pivot, Vector3(0.0, -0.51, -0.12), Vector3(0.25, 0.13, 0.34), dark_material)
	_add_sphere(right_leg_pivot, Vector3(0.0, -0.51, -0.12), Vector3(0.25, 0.13, 0.34), dark_material)

	# Tentáculos dorsais assimétricos dão a sensação de corpo viscoso vivo.
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := float(i / 2)
		var tentacle := _add_capsule(body_visual, Vector3(side * (0.38 + row * 0.07), 1.48 - row * 0.30, 0.36), 0.085 - row * 0.012, 0.62 - row * 0.06, fur_material)
		tentacle.rotation.z = side * (0.65 + row * 0.18)
		tentacle.rotation.x = -0.35
		_add_sphere(body_visual, Vector3(side * (0.65 + row * 0.08), 1.72 - row * 0.31, 0.43), Vector3(0.105, 0.12, 0.12), accent_material)

	# Filetes brilhantes discretos percorrem o peito e os ombros.
	for side in [-1.0, 1.0]:
		var vein := _add_capsule(body_visual, Vector3(side * 0.43, 1.32, -0.39), 0.035, 0.52, accent_material)
		vein.rotation.z = side * -0.42
		for finger in range(3):
			var claw := _add_sphere(body_visual, Vector3(side * (0.62 + float(finger) * 0.10), 0.28 - absf(float(finger) - 1.0) * 0.035, -0.20), Vector3(0.055, 0.14, 0.065), accent_material)
			claw.rotation.z = side * -0.24

	_create_skin_accessories()
	_create_animated_tentacles()

func _create_skin_accessories() -> void:
	for i in range(6):
		var accessory := Node3D.new()
		accessory.name = "SymbioteVariant_%d" % i
		accessory.visible = i == skin_index
		body_visual.add_child(accessory)
		skin_accessories.append(accessory)

	var accent := _make_material(Color("#a8c7d8"))
	var glow := _make_material(Color("#d9f7ff"))
	glow.emission_enabled = true
	glow.emission = Color("#70dfff")
	glow.emission_energy_multiplier = 0.55
	# Silhuetas exclusivas: cada skin muda a anatomia, não apenas a cor.
	var amber := _make_material(Color("#d8a45e"))
	var moss := _make_material(Color("#78c98b"))
	var ice := _make_material(Color("#9ceeff"))
	var magma := _make_material(Color("#ff6848"))
	var void_glow := _make_material(Color("#c58aff"))
	var gold := _make_material(Color("#ffe09a"))
	# Abissal: placas laterais lisas.
	for side in [-1.0, 1.0]:
		_add_sphere(skin_accessories[0], Vector3(side * 0.49, 1.05, -0.02), Vector3(0.18, 0.36, 0.28), amber)
	# Esporo: coroa de espinhos orgânicos.
	for i in range(5):
		var angle := -0.9 + float(i) * 0.45
		var spine := _add_capsule(skin_accessories[1], Vector3(sin(angle) * 0.36, 2.28, cos(angle) * 0.08), 0.075, 0.48, moss)
		spine.rotation.z = -angle * 0.8
	# Glacial: cristais facetados nos ombros e na testa.
	for side in [-1.0, 1.0]:
		var crystal := _add_sphere(skin_accessories[2], Vector3(side * 0.48, 1.38, 0.02), Vector3(0.16, 0.42, 0.16), ice)
		crystal.rotation.z = side * -0.42
	# Magma: espinhos curtos e sulcos luminosos.
	for i in range(4):
		var ridge := _add_capsule(skin_accessories[3], Vector3(-0.34 + float(i) * 0.22, 1.64, 0.30), 0.065, 0.36, magma)
		ridge.rotation.z = -0.55
	# Vazio: anéis orbitais assimétricos.
	_add_torus(skin_accessories[4], Vector3(0.0, 2.28, 0.04), 0.42, 0.045, void_glow).rotation.x = 0.55
	_add_torus(skin_accessories[4], Vector3(0.0, 1.05, 0.34), 0.52, 0.035, void_glow).rotation.x = 1.15
	# Áureo: crista e marcas de energia.
	for side in [-1.0, 1.0]:
		var horn := _add_capsule(skin_accessories[5], Vector3(side * 0.30, 2.24, 0.02), 0.09, 0.50, gold)
		horn.rotation.z = side * -0.62
	_add_torus(skin_accessories[5], Vector3(0.0, 2.42, 0.0), 0.34, 0.045, gold).rotation.x = 0.2
	# Cada variante recebe uma marca orgânica discreta, sem armadura ou roupa.
	for side in [-1.0, 1.0]:
		_add_sphere(skin_accessories[0], Vector3(side * 0.47, 1.20, -0.24), Vector3(0.07, 0.23, 0.07), accent)
		var moss_spike := _add_capsule(skin_accessories[1], Vector3(side * 0.37, 2.18, 0.04), 0.07, 0.30, accent)
		moss_spike.rotation.z = side * -0.55
		var ice_spike := _add_sphere(skin_accessories[2], Vector3(side * 0.31, 2.24, 0.02), Vector3(0.08, 0.25, 0.08), glow)
		ice_spike.rotation.z = side * -0.45
		_add_sphere(skin_accessories[3], Vector3(side * 0.42, 1.48, -0.12), Vector3(0.10, 0.25, 0.10), accent)
		_add_capsule(skin_accessories[4], Vector3(side * 0.38, 2.16, 0.08), 0.065, 0.26, glow).rotation.z = side * -0.4
		_add_sphere(skin_accessories[5], Vector3(side * 0.45, 1.83, 0.18), Vector3(0.09, 0.09, 0.09), glow)

func _create_animated_tentacles() -> void:
	# Seis apêndices segmentados: cada elo segue o anterior com atraso de fase.
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := float(i / 2)
		var root := Node3D.new()
		root.name = "AnimatedTendril_%02d" % i
		root.position = Vector3(side * (0.34 + row * 0.09), 1.55 - row * 0.24, 0.40)
		body_visual.add_child(root)
		var parent: Node3D = root
		for segment_index in range(3):
			var segment := _add_capsule(parent, Vector3(0.0, -0.22, 0.025), 0.105 - float(segment_index) * 0.022, 0.56 - float(segment_index) * 0.08, fur_material)
			segment.name = "TendrilSegment_%d" % segment_index
			segment.rotation.z = side * 0.08
			parent = segment
		animated_tentacle_roots.append(root)

func _animate_tentacles(speed: float) -> void:
	for i in range(animated_tentacle_roots.size()):
		var root := animated_tentacle_roots[i]
		if not is_instance_valid(root):
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var phase := animation_time * (2.2 + speed * 0.16) + float(i) * 1.17
		root.rotation.z = side * (0.20 + sin(phase) * (0.18 + locomotion_blend * 0.24))
		root.rotation.x = cos(phase * 0.78) * (0.12 + locomotion_blend * 0.20)
		var child: Node = root.get_child(0) if root.get_child_count() > 0 else null
		var segment_index := 0
		while child is Node3D and segment_index < 3:
			var segment := child as Node3D
			segment.rotation.z = side * sin(phase + float(segment_index) * 0.85) * 0.24
			segment.rotation.x = cos(phase * 0.8 + float(segment_index)) * 0.18
			child = segment.get_child(0) if segment.get_child_count() > 0 else null
			segment_index += 1

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _add_torus(parent: Node3D, pos: Vector3, radius: float, thickness: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _add_sphere(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	node.mesh = mesh
	node.position = pos
	node.scale = size * 2.0
	node.material_override = material
	parent.add_child(node)
	return node

func _add_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _make_organic_skin_texture() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.055
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.48
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#18252b"))
	ramp.add_point(0.34, Color("#52656a"))
	ramp.add_point(0.68, Color("#a8c0b8"))
	ramp.set_color(1, Color("#e3f4e9"))
	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	return texture

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.28
	material.metallic = 0.08
	material.specular = 0.72
	material.clearcoat_enabled = true
	material.clearcoat = 0.38
	return material

func _animate_character(delta: float, input_vector: Vector2) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var target_blend := clampf(speed / SPRINT_SPEED, 0.0, 1.0)
	locomotion_blend = move_toward(locomotion_blend, target_blend, delta * 5.5)
	if speed > 0.25:
		var move_dir := Vector3(velocity.x, 0.0, velocity.z).normalized()
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		body_visual.rotation.y = lerp_angle(body_visual.rotation.y, target_yaw, minf(delta * 10.0, 1.0))
	var grounded := is_on_floor()
	var moving := speed > 0.45
	if action_pulse > 0.0:
		animation_state = &"absorb"
	elif landing_bounce > 0.12:
		animation_state = &"land"
	elif not grounded:
		animation_state = &"air"
	elif speed > MOVE_SPEED * 0.88:
		animation_state = &"sprint"
	elif moving:
		animation_state = &"run"
	else:
		animation_state = &"idle"
	var phase := animation_time * (5.0 + speed * 0.75)
	var swing := sin(phase) * 0.52 * locomotion_blend
	var jelly := sin(animation_time * 3.4) * 0.018 + locomotion_blend * 0.012
	if is_instance_valid(torso):
		torso.scale = torso_base_scale * Vector3(1.0 + jelly, 1.0 - jelly * 0.72, 1.0 + jelly)
	if is_instance_valid(head_pivot):
		head_pivot.rotation.z = sin(animation_time * 2.1) * 0.025 + input_vector.x * -0.035
		head_pivot.rotation.x = sin(animation_time * 1.6) * 0.018 + (0.06 if animation_state == &"sprint" else 0.0)
	if is_instance_valid(jaw_mesh):
		var jaw_open := 0.10 if animation_state == &"absorb" else (0.035 if animation_state == &"sprint" else 0.0)
		jaw_mesh.scale = jaw_base_scale * Vector3(1.0, 1.0 + jaw_open, 1.0)
		jaw_mesh.rotation.x = -jaw_open * 0.35
	var bounce := absf(cos(phase)) * 0.045 * locomotion_blend
	if landing_bounce > 0.0:
		bounce += landing_bounce * 0.35
	if is_instance_valid(left_arm_pivot):
		left_arm_pivot.rotation.x = swing
		right_arm_pivot.rotation.x = -swing
		left_leg_pivot.rotation.x = -swing * 0.85
		right_leg_pivot.rotation.x = swing * 0.85
		if not grounded:
			left_arm_pivot.rotation.x = -0.72
			right_arm_pivot.rotation.x = -0.72
			left_leg_pivot.rotation.x = 0.34
			right_leg_pivot.rotation.x = -0.34
	if action_pulse > 0.0:
		bounce += action_pulse * 0.20
		action_pulse = maxf(0.0, action_pulse - delta * 2.8)
	body_visual.position.y = bounce
	var body_squash := 1.0 + sin(phase * 2.0) * 0.018 * locomotion_blend
	body_visual.scale = morph_scale * (1.0 + minf(float(growth_level - 1) * 0.025, 0.45)) * Vector3(1.0, body_squash, 1.0 + (1.0 - body_squash) * 0.35)
	body_visual.rotation.z = -input_vector.x * 0.07 * locomotion_blend
	_animate_tentacles(speed)

func rotate_camera(delta_position: Vector2) -> void:
	yaw -= delta_position.x * LOOK_SENSITIVITY
	pitch = clampf(pitch - delta_position.y * LOOK_SENSITIVITY, deg_to_rad(-35.0), deg_to_rad(32.0))
	camera_pivot.rotation = Vector3(pitch, yaw, 0.0)

func set_growth_level(level: int) -> void:
	growth_level = maxi(1, level)
	var level_scale := 1.0 + minf(float(growth_level - 1) * 0.025, 0.45)
	body_visual.scale = morph_scale * level_scale

func cycle_skin() -> void:
	skin_index = (skin_index + 1) % skin_names.size()
	_apply_skin_palette()
	_set_form_label()

func _apply_skin_palette() -> void:
	var fur: Color = skin_palette[skin_index]
	var accent: Color = skin_accent_palette[skin_index]
	if is_instance_valid(fur_material):
		fur_material.albedo_color = fur
	if is_instance_valid(accent_material):
		accent_material.albedo_color = accent
	if is_instance_valid(dark_material):
		dark_material.albedo_color = Color("#24212b").lerp(fur.darkened(0.72), 0.18)
	if is_instance_valid(light_material):
		light_material.albedo_color = fur.lightened(0.58)
	if is_instance_valid(fur_material):
		fur_material.roughness = 0.24 + float(skin_index % 3) * 0.08
		fur_material.metallic = 0.03 if skin_index == 1 else (0.18 if skin_index == 5 else 0.07)
	for i in range(skin_accessories.size()):
		skin_accessories[i].visible = i == skin_index
		# Cada variante conserva materiais e cores próprios.
func _tint_skin_accessory(root: Node, tint: Color) -> void:
	for child in root.get_children():
		if child is GeometryInstance3D:
			var mesh_node := child as GeometryInstance3D
			var material := mesh_node.material_override as StandardMaterial3D
			if material != null:
				material.albedo_color = tint
				if material.emission_enabled:
					material.emission = tint
		_tint_skin_accessory(child, tint)

func cycle_form() -> void:
	current_form = (current_form + 1) % form_names.size()
	var form_scales: Array[Vector3] = [
		Vector3.ONE, Vector3(1.38, 1.30, 1.38), Vector3(0.78, 0.88, 0.78),
		Vector3(1.08, 1.18, 1.08), Vector3(1.16, 1.08, 1.16)
	]
	morph_scale = form_scales[current_form]
	body_visual.scale = morph_scale * (1.0 + minf(float(growth_level - 1) * 0.025, 0.45))
	var glow_colors: Array[Color] = [Color(0.92,0.55,0.20), Color(0.38,0.82,0.42), Color(0.35,0.82,1.0), Color(0.55,0.48,1.0), Color(0.15,0.92,0.85)]
	accent_material.albedo_color = glow_colors[current_form]
	_set_form_label()
	_play_morph_pulse()

func transform_into_looked_at_object() -> bool:
	# A mira de um .io não depende da câmera: procura o alvo à frente no plano da arena.
	var direction := Vector3(velocity.x, 0.0, velocity.z)
	if direction.length_squared() < 0.04:
		direction = -body_visual.global_basis.z
	direction.y = 0.0
	direction = direction.normalized()
	var origin := global_position + Vector3.UP * 0.95
	var endpoint := origin + direction * 8.0
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		cycle_form()
		return true
	var collider: Object = hit.get("collider")
	if collider == null or collider == self:
		cycle_form()
		return true
	custom_object_active = true
	custom_object_name = str(collider.name)
	var target_color: Color = Color(0.28, 0.72, 0.88)
	if collider is GeometryInstance3D:
		var source_material: Material = (collider as GeometryInstance3D).get_active_material(0)
		if source_material is StandardMaterial3D:
			target_color = (source_material as StandardMaterial3D).albedo_color
	var bounds_scale: Vector3 = Vector3.ONE
	if collider is Node3D:
		bounds_scale = (collider as Node3D).global_basis.get_scale()
	morph_scale = Vector3(
		clampf(bounds_scale.x, 0.72, 1.55),
		clampf(bounds_scale.y, 0.72, 1.55),
		clampf(bounds_scale.z, 0.72, 1.55)
	)
	fur_material.albedo_color = target_color
	accent_material.albedo_color = target_color.lightened(0.32)
	body_visual.scale = morph_scale * (1.0 + minf(float(growth_level - 1) * 0.025, 0.45))
	_play_morph_pulse()
	_set_form_label()
	return true

func play_absorb_feedback() -> void:
	landing_bounce = 0.24
	action_pulse = 1.0
	_play_morph_pulse()

func toggle_dissolve() -> void:
	dissolved = not dissolved
	if dissolved:
		morphing = true
	else:
		morphing = false
	_play_morph_pulse()

func _set_character_alpha(alpha: float) -> void:
	var nodes: Array[Node] = []
	_collect_character_nodes(body_visual, nodes)
	for item in nodes:
		if item is GeometryInstance3D:
			var geometry := item as GeometryInstance3D
			var source := geometry.material_override as StandardMaterial3D
			if source != null:
				source.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				source.albedo_color.a = alpha

func _collect_character_nodes(root: Node, output: Array[Node]) -> void:
	output.append(root)
	for child in root.get_children():
		_collect_character_nodes(child, output)

func _play_morph_pulse() -> void:
	landing_bounce = 0.32
	action_pulse = 1.0

func _set_form_label() -> void:
	if is_instance_valid(form_label):
		var label_text: String = str(form_names[current_form])
		if custom_object_active:
			label_text = str(custom_object_name).to_upper()
		form_label.text = label_text + "  |  " + skin_names[skin_index]

func _smooth(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
