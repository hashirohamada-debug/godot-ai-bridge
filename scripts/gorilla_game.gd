extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/gorilla_player.gd")
const CONTROLS_SCRIPT = preload("res://scripts/touch_controls.gd")
const ARENA_RADIUS := 46.0

var player: CharacterBody3D
var controls: Control
var status_label: Label
var timer_label: Label
var round_time := 180.0
var round_active := true
var infected_count := 0
var bots: Array[CharacterBody3D] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_create_environment()
	_create_forest()
	_create_player()
	_create_hud()
	_create_bots(4)

func _process(delta: float) -> void:
	if round_active:
		round_time = maxf(0.0, round_time - delta)
		timer_label.text = "%02d:%02d" % [int(ceil(round_time)) / 60, int(ceil(round_time)) % 60]
		if round_time <= 0.0:
			status_label.text = "VOCÊ SOBREVIVEU!"
			round_active = false

func _create_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.72, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 0.95)
	env.ambient_light_energy = 0.8
	env_node.environment = env
	add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	add_child(sun)

	# Ground is a solid, clearly visible slab with matching collision.
	# Its top surface is exactly at Y=0, where the player spawns.
	var floor_body := StaticBody3D.new()
	floor_body.name = "GORILLA_GROUND"
	floor_body.position.y = -0.55
	floor_body.collision_layer = 1
	floor_body.collision_mask = 1

	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(ARENA_RADIUS * 2.0 + 12.0, 1.1, ARENA_RADIUS * 2.0 + 12.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var floor_mesh := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = floor_shape.size
	floor_mesh.mesh = ground_mesh
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.30, 0.62, 0.20)
	ground_mat.roughness = 1.0
	ground_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	floor_mesh.material_override = ground_mat
	floor_body.add_child(floor_mesh)
	add_child(floor_body)

func _create_forest() -> void:
	for i in range(34):
		var angle := TAU * float(i) / 34.0
		var radius := rng.randf_range(14.0, 42.0)
		_create_tree(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius), rng.randf_range(0.8, 1.45))
	for i in range(14):
		var pos := Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
		if pos.length() > 8.0:
			_create_rock(pos, rng.randf_range(0.65, 1.5))
	_create_stump(Vector3(0, 0, -8))
	_create_platform(Vector3(-10, 3.2, -15), Vector3(7, 0.6, 5))
	_create_platform(Vector3(11, 5.0, 7), Vector3(6, 0.6, 6))
	_create_platform(Vector3(-18, 7.0, 9), Vector3(5, 0.6, 5))

func _create_tree(pos: Vector3, scale_factor: float) -> void:
	var tree := StaticBody3D.new()
	tree.position = pos
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.38 * scale_factor
	trunk_mesh.bottom_radius = 0.58 * scale_factor
	trunk_mesh.height = 5.5 * scale_factor
	trunk.mesh = trunk_mesh
	trunk.position.y = trunk_mesh.height * 0.5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28, 0.16, 0.09)
	trunk.material_override = bark
	tree.add_child(trunk)
	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.48 * scale_factor
	trunk_shape.height = 5.5 * scale_factor
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = trunk_mesh.height * 0.5
	tree.add_child(trunk_collision)
	var leaves := MeshInstance3D.new()
	var crown := SphereMesh.new()
	crown.radius = 2.3 * scale_factor
	crown.height = 4.6 * scale_factor
	leaves.mesh = crown
	leaves.position.y = 5.0 * scale_factor
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.12 + rng.randf() * 0.08, 0.34 + rng.randf() * 0.12, 0.10)
	leaf_mat.roughness = 1.0
	leaves.material_override = leaf_mat
	tree.add_child(leaves)
	var crown_collision := CollisionShape3D.new()
	var crown_shape := SphereShape3D.new()
	crown_shape.radius = 2.0 * scale_factor
	crown_collision.shape = crown_shape
	crown_collision.position.y = 5.0 * scale_factor
	tree.add_child(crown_collision)
	add_child(tree)

func _create_rock(pos: Vector3, size_factor: float) -> void:
	var rock := StaticBody3D.new()
	rock.position = pos + Vector3(0, 0.55 * size_factor, 0)
	var mesh_node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size_factor
	mesh.height = size_factor * 1.6
	mesh_node.mesh = mesh
	mesh_node.scale = Vector3(1.4, 0.8, 1.1)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36, 0.39, 0.34)
	mesh_node.material_override = material
	rock.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = size_factor
	collision.shape = shape
	collision.scale = Vector3(1.4, 0.8, 1.1)
	rock.add_child(collision)
	add_child(rock)

func _create_stump(pos: Vector3) -> void:
	var stump := StaticBody3D.new()
	stump.position = pos
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.8
	mesh.bottom_radius = 2.0
	mesh.height = 1.1
	mesh_node.mesh = mesh
	mesh_node.position.y = 0.55
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.38, 0.23, 0.12)
	mesh_node.material_override = material
	stump.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.9
	shape.height = 1.1
	collision.shape = shape
	collision.position.y = 0.55
	stump.add_child(collision)
	add_child(stump)

func _create_platform(pos: Vector3, dimensions: Vector3) -> void:
	var platform := StaticBody3D.new()
	platform.position = pos
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.25, 0.15)
	mesh_node.material_override = material
	platform.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	platform.add_child(collision)
	add_child(platform)

func _create_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "LocalGorilla"
	player.position = Vector3(0, 0.2, 5)
	player.collision_layer = 1
	player.collision_mask = 1
	add_child(player)
	player.tagged.connect(_on_player_tagged)

func _create_bots(count: int) -> void:
	for i in range(count):
		var bot := CharacterBody3D.new()
		bot.name = "ForestBot_%02d" % i
		bot.position = Vector3(rng.randf_range(-25, 25), 0.2, rng.randf_range(-25, 25))
		var shape_node := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.42
		capsule.height = 1.5
		shape_node.shape = capsule
		shape_node.position.y = 0.75
		bot.add_child(shape_node)
		var visual := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.42
		mesh.height = 1.5
		visual.mesh = mesh
		visual.position.y = 0.75
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.1, 0.62, 0.28) if i == 0 else Color(0.48, 0.27, 0.16)
		visual.material_override = material
		bot.add_child(visual)
		bot.set_meta("bot_speed", rng.randf_range(3.0, 4.5))
		bot.set_meta("is_infected", i == 0)
		add_child(bot)
		bots.append(bot)

func _physics_process(delta: float) -> void:
	if not round_active or not is_instance_valid(player):
		return
	for bot in bots:
		if not is_instance_valid(bot):
			continue
		var direction := player.global_position - bot.global_position
		direction.y = 0
		if direction.length() > 1.35:
			direction = direction.normalized()
			var speed := float(bot.get_meta("bot_speed"))
			bot.velocity.x = direction.x * speed
			bot.velocity.z = direction.z * speed
		else:
			bot.velocity.x = 0
			bot.velocity.z = 0
		bot.velocity.y -= 18.0 * delta
		bot.move_and_slide()
		if bot.global_position.distance_to(player.global_position) < 1.25:
			_on_player_tagged()

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "GORILLA TAG MOBILE  •  BUILD NOVA"
	title.position = Vector2(22, 18)
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(title)
	timer_label = Label.new()
	timer_label.text = "03:00"
	timer_label.position = Vector2(22, 52)
	timer_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(timer_label)
	status_label = Label.new()
	status_label.text = "BUILD 02 ATIVO  |  FUJA DOS GORILAS!"
	status_label.position = Vector2(22, 82)
	status_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(status_label)

	controls = CONTROLS_SCRIPT.new()
	controls.name = "MobileControls"
	layer.add_child(controls)
	controls.hands_changed.connect(_on_hands_changed)
	controls.look_changed.connect(_on_look_changed)
	controls.jump_pressed.connect(_on_jump_pressed)

func _on_hands_changed(left: Vector2, right: Vector2) -> void:
	if is_instance_valid(player):
		player.set_hand_inputs(left, right)

func _on_look_changed(delta: Vector2) -> void:
	if is_instance_valid(player):
		player.add_look_input(delta)

func _on_jump_pressed() -> void:
	if is_instance_valid(player):
		player.request_jump()

func _on_player_tagged() -> void:
	if not round_active:
		return
	status_label.text = "VOCÊ FOI PEGO! TOQUE PARA RECOMEÇAR"
	round_active = false
