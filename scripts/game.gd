extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ABSORBABLE_SCRIPT = preload("res://scripts/absorbable.gd")
const JOYSTICK_SCRIPT = preload("res://addons/virtual_joystick_DX/vjdx_core_script.gd")
const ARENA_RADIUS: float = 42.0
const STARTING_OBJECTS: int = 150

var player: CharacterBody3D
var camera: Camera3D
var mass_label: Label
var form_label: Label
var joystick: Variant
var rng := RandomNumberGenerator.new()
var next_matter_id: int = 0

func _ready() -> void:
	rng.randomize()
	_create_world()
	_create_player()
	_create_camera()
	_create_hud()
	_spawn_matter(STARTING_OBJECTS, false)

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var player_mass: float = float(player.get("mass"))
		var zoom_factor: float = 1.0 + log(maxf(player_mass, 1.0)) * 0.22
		var camera_height: float = 23.0 * zoom_factor
		var target := player.global_position + Vector3(0.0, camera_height, camera_height * 0.65)
		camera.global_position = camera.global_position.lerp(target, 0.08)
		camera.look_at(player.global_position, Vector3.UP)

func _create_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.018, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.68, 0.82)
	environment.ambient_light_energy = 0.7
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	sun.light_energy = 1.15
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "ArenaFloor"
	var floor_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(ARENA_RADIUS * 2.0, 1.0, ARENA_RADIUS * 2.0)
	floor_shape.shape = box_shape
	floor_shape.position.y = -0.55
	floor_body.add_child(floor_shape)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(ARENA_RADIUS * 2.0, ARENA_RADIUS * 2.0)
	floor_mesh.mesh = plane
	floor_mesh.position.y = -1.05
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.035, 0.052, 0.072)
	floor_material.roughness = 0.92
	floor_mesh.material_override = floor_material
	floor_body.add_child(floor_mesh)
	add_child(floor_body)

	var grid_instance := MeshInstance3D.new()
	var grid_mesh := ImmediateMesh.new()
	var grid_material := StandardMaterial3D.new()
	grid_material.albedo_color = Color(0.08, 0.16, 0.19, 0.5)
	grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grid_mesh.surface_begin(Mesh.PRIMITIVE_LINES, grid_material)
	for line_index in range(-int(ARENA_RADIUS), int(ARENA_RADIUS) + 1, 3):
		var coordinate := float(line_index)
		grid_mesh.surface_add_vertex(Vector3(coordinate, -1.035, -ARENA_RADIUS))
		grid_mesh.surface_add_vertex(Vector3(coordinate, -1.035, ARENA_RADIUS))
		grid_mesh.surface_add_vertex(Vector3(-ARENA_RADIUS, -1.035, coordinate))
		grid_mesh.surface_add_vertex(Vector3(ARENA_RADIUS, -1.035, coordinate))
	grid_mesh.surface_end()
	grid_instance.mesh = grid_mesh
	add_child(grid_instance)

func _create_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.position = Vector3(0.0, 0.65, 0.0)
	player.collision_layer = 1
	player.collision_mask = 1
	add_child(player)
	player.connect("mass_changed", _on_player_mass_changed)
	player.connect("matter_absorbed", _on_matter_absorbed)

func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ArenaCamera"
	camera.position = Vector3(0.0, 23.0, 15.0)
	camera.current = true
	camera.fov = 52.0
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(220.0, 82.0)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	mass_label = Label.new()
	mass_label.text = "MASSA  1.00"
	mass_label.add_theme_font_size_override("font_size", 22)
	column.add_child(mass_label)
	form_label = Label.new()
	form_label.text = "FORMA  COLÔNIA"
	column.add_child(form_label)
	var hint := Label.new()
	hint.text = "Use o analógico • Absorva os menores"
	hint.position = Vector2(18.0, 112.0)
	layer.add_child(hint)

	joystick = JOYSTICK_SCRIPT.new()
	joystick.name = "MovementJoystick"
	joystick.position = Vector2(28.0, get_viewport().get_visible_rect().size.y - 196.0)
	joystick.size = Vector2(168.0, 168.0)
	joystick.joystick_radius = 72.0
	joystick.thumb_radius = 27.0
	joystick.deadzone = 0.08
	joystick.debug_deadzone = false
	joystick.debug_clampzone = false
	joystick.debug_show_region = false
	joystick.auto_hide_on_physical_input = false
	joystick.auto_show_on_touch = true
	joystick.region_x = 0.0
	joystick.region_y = 0.0
	joystick.region_w = get_viewport().get_visible_rect().size.x * 0.56
	joystick.region_h = get_viewport().get_visible_rect().size.y
	layer.add_child(joystick)
	joystick.connect("joystick_moved", _on_joystick_moved)
	joystick.connect("joystick_released", _on_joystick_released)

func _on_joystick_moved(direction: Vector2) -> void:
	if is_instance_valid(player):
		player.call("set_move_input", direction)

func _on_joystick_released() -> void:
	if is_instance_valid(player):
		player.call("clear_move_input")

func _on_player_mass_changed(new_mass: float, new_form: String) -> void:
	if is_instance_valid(mass_label):
		mass_label.text = "MASSA  %.2f" % new_mass
	if is_instance_valid(form_label):
		form_label.text = "FORMA  " + new_form.to_upper()

func _on_matter_absorbed(_new_mass: float, _new_form: String) -> void:
	_spawn_matter(1, true)

func _spawn_matter(amount: int, scale_with_player: bool = true) -> void:
	var colors: Array[Color] = [
		Color(0.25, 0.82, 0.95),
		Color(0.95, 0.48, 0.26),
		Color(0.68, 0.42, 0.98),
		Color(0.34, 0.9, 0.48),
		Color(0.98, 0.76, 0.28)
	]
	var forms: Array[String] = ["orb", "cube", "capsule", "crystal"]
	var current_mass: float = float(player.get("mass")) if scale_with_player and is_instance_valid(player) else 1.0
	var max_spawn_mass: float = maxf(0.48, current_mass * 0.72)
	for _index in range(amount):
		var matter = ABSORBABLE_SCRIPT.new()
		matter.name = "Matter_%04d" % next_matter_id
		next_matter_id += 1
		var angle := rng.randf_range(0.0, TAU)
		var distance := sqrt(rng.randf()) * (ARENA_RADIUS - 3.0)
		matter.position = Vector3(cos(angle) * distance, 0.25, sin(angle) * distance)
		matter.mass_value = rng.randf_range(0.06, max_spawn_mass)
		matter.form_id = forms[rng.randi_range(0, forms.size() - 1)]
		matter.body_color = colors[rng.randi_range(0, colors.size() - 1)]
		add_child(matter)
