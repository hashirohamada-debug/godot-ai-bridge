extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

var player_ref: Node
var joystick_finger := -1
var camera_finger := -1
var joystick_origin := Vector2.ZERO
var camera_last_position := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var camera_sensitivity := 0.006

func _ready() -> void:
	_setup_environment()
	_create_ground()
	_create_water()
	_create_trees()
	_create_animals()
	_create_car()
	_create_player()
	_create_mobile_controls()

func _setup_environment() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.42, 0.72)
	sky_material.sky_horizon_color = Color(0.72, 0.84, 0.95)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.88)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 1.25
	add_child(sun)

func _create_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(180, 180)
	ground.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.48, 0.20)
	material.roughness = 1.0
	ground.material_override = material
	ground.position.y = -0.08
	add_child(ground)
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(180, 0.2, 180)
	collision.shape = shape
	collision.position.y = -0.1
	floor_body.add_child(collision)
	add_child(floor_body)

func _create_water() -> void:
	var water := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(22, 16)
	water.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.48, 0.72, 0.82)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.18
	water.material_override = material
	water.position = Vector3(12, 0.03, 9)
	add_child(water)

func _create_trees() -> void:
	for i in range(22):
		var x := float((i * 17) % 75) - 37.0
		var z := float((i * 29) % 75) - 37.0
		if Vector2(x - 12.0, z - 9.0).length() < 15.0:
			continue
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.22
		trunk_mesh.bottom_radius = 0.34
		trunk_mesh.height = 2.2
		trunk.mesh = trunk_mesh
		trunk.position = Vector3(x, 1.1, z)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.30, 0.16, 0.08)
		trunk.material_override = bark
		add_child(trunk)
		var leaves := MeshInstance3D.new()
		var leaves_mesh := SphereMesh.new()
		leaves_mesh.radius = 1.35
		leaves_mesh.height = 2.4
		leaves.mesh = leaves_mesh
		leaves.position = Vector3(x, 2.9, z)
		var leaf_material := StandardMaterial3D.new()
		leaf_material.albedo_color = Color(0.12, 0.38 + float(i % 3) * 0.04, 0.13)
		leaves.material_override = leaf_material
		add_child(leaves)

func _create_animals() -> void:
	for i in range(5):
		var animal := Node3D.new()
		animal.position = Vector3(-10.0 + i * 3.2, 0, -7.0 - (i % 2) * 3.0)
		add_child(animal)
		var body := MeshInstance3D.new()
		var body_mesh := SphereMesh.new()
		body_mesh.radius = 0.65
		body_mesh.height = 1.0
		body.mesh = body_mesh
		body.scale = Vector3(1.25, 0.8, 0.8)
		body.position.y = 0.72
		var fur := StandardMaterial3D.new()
		fur.albedo_color = Color(0.88, 0.84, 0.72)
		body.material_override = fur
		animal.add_child(body)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.32
		head_mesh.height = 0.58
		head.mesh = head_mesh
		head.position = Vector3(0.62, 0.95, -0.12)
		head.material_override = fur
		animal.add_child(head)

func _create_car() -> void:
	var car := Node3D.new()
	car.position = Vector3(5, 0, -5)
	add_child(car)
	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.2, 0.65, 4.0)
	chassis.mesh = chassis_mesh
	chassis.position.y = 0.75
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.82, 0.12, 0.08)
	chassis.material_override = paint
	car.add_child(chassis)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.75, 0.8, 2.0)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.42, -0.25)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.15, 0.25, 0.32)
	cabin.material_override = glass
	car.add_child(cabin)
	for x in [-1.05, 1.05]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.42
			wheel_mesh.bottom_radius = 0.42
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.42, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.035, 0.035, 0.04)
			wheel.material_override = rubber
			car.add_child(wheel)

func _create_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player_ref = player
	player.position = Vector3(0, 0.2, 2)
	add_child(player)

func _create_mobile_controls() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	if not InputMap.has_action("morph"):
		InputMap.add_action("morph")
	_add_key("morph", KEY_M)

	var layer := CanvasLayer.new()
	add_child(layer)

	# Analógico virtual no canto inferior esquerdo.
	joystick_base = Panel.new()
	joystick_base.name = "MovementJoystick"
	joystick_base.size = Vector2(132, 132)
	joystick_base.position = Vector2(28, -160)
	joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.04, 0.05, 0.07, 0.42)
	base_style.corner_radius_top_left = 66
	base_style.corner_radius_top_right = 66
	base_style.corner_radius_bottom_left = 66
	base_style.corner_radius_bottom_right = 66
	base_style.border_width_left = 2
	base_style.border_width_top = 2
	base_style.border_width_right = 2
	base_style.border_width_bottom = 2
	base_style.border_color = Color(1, 1, 1, 0.35)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	layer.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(56, 56)
	joystick_knob.position = Vector2(38, 38)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.92, 0.94, 0.98, 0.78)
	knob_style.corner_radius_top_left = 28
	knob_style.corner_radius_top_right = 28
	knob_style.corner_radius_bottom_left = 28
	knob_style.corner_radius_bottom_right = 28
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)

	# Arrastar o lado direito da tela controla a câmera.
	var camera_hint := Label.new()
	camera_hint.text = "DESLIZE PARA MOVER A CÂMERA"
	camera_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	camera_hint.position = Vector2(-250, -34)
	camera_hint.add_theme_font_size_override("font_size", 11)
	camera_hint.modulate = Color(1, 1, 1, 0.48)
	camera_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(camera_hint)

	var morph_button := Button.new()
	morph_button.text = "ABSORVER /\nTRANSFORMAR"
	morph_button.custom_minimum_size = Vector2(156, 64)
	morph_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	morph_button.position = Vector2(-174, -82)
	morph_button.add_theme_font_size_override("font_size", 14)
	morph_button.pressed.connect(_on_morph_pressed)
	layer.add_child(morph_button)

	var dissolve_button := Button.new()
	dissolve_button.text = "ESPALHAR BLOCOS"
	dissolve_button.custom_minimum_size = Vector2(144, 48)
	dissolve_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dissolve_button.position = Vector2(-166, -142)
	dissolve_button.add_theme_font_size_override("font_size", 12)
	dissolve_button.pressed.connect(_on_dissolve_pressed)
	layer.add_child(dissolve_button)

	var title := Label.new()
	title.text = "FORMA: HUMANOIDE"
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = Vector2(18, 18)
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)
	if is_instance_valid(player_ref):
		player_ref.set("form_label", title)

func _input(event: InputEvent) -> void:
	var screen_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen_size.x * 0.48 and event.position.y > screen_size.y * 0.48 and joystick_finger == -1:
				joystick_finger = event.index
				joystick_origin = joystick_base.position + joystick_base.size * 0.5
				_update_joystick(event.position)
			elif event.position.x >= screen_size.x * 0.48 and camera_finger == -1:
				camera_finger = event.index
				camera_last_position = event.position
		else:
			if event.index == joystick_finger:
				joystick_finger = -1
				_reset_joystick()
			if event.index == camera_finger:
				camera_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_finger:
			_update_joystick(event.position)
		elif event.index == camera_finger:
			_rotate_camera(event.position - camera_last_position)
			camera_last_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			camera_finger = -2
			camera_last_position = event.position
		else:
			camera_finger = -1
	elif event is InputEventMouseMotion and camera_finger == -2:
		_rotate_camera(event.position - camera_last_position)
		camera_last_position = event.position

func _update_joystick(screen_position: Vector2) -> void:
	if not is_instance_valid(joystick_base):
		return
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var offset := screen_position - center
	var radius := 48.0
	if offset.length() > radius:
		offset = offset.normalized() * radius
	joystick_knob.position = joystick_base.size * 0.5 - joystick_knob.size * 0.5 + offset
	var strength := offset / radius
	_set_move_action("move_right", maxf(strength.x, 0.0))
	_set_move_action("move_left", maxf(-strength.x, 0.0))
	_set_move_action("move_back", maxf(strength.y, 0.0))
	_set_move_action("move_forward", maxf(-strength.y, 0.0))

func _set_move_action(action: String, strength: float) -> void:
	if strength > 0.08:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _reset_joystick() -> void:
	if is_instance_valid(joystick_knob):
		joystick_knob.position = joystick_base.size * 0.5 - joystick_knob.size * 0.5
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action)

func _rotate_camera(delta_position: Vector2) -> void:
	if not is_instance_valid(player_ref) or not is_instance_valid(player_ref.camera_pivot):
		return
	player_ref.call("rotate_camera", delta_position)

func _on_dissolve_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("toggle_dissolve")

func _on_morph_pressed() -> void:
	var player := get_node_or_null("Player")
	if player:
		player.call("transform_into_looked_at_object")


func _add_key(action: String, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _add_spacer(grid: GridContainer) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(58, 52)
	grid.add_child(spacer)

func _add_control_button(grid: GridContainer, caption: String, action: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 52)
	button.add_theme_font_size_override("font_size", 22)
	button.button_down.connect(_press_action.bind(action))
	button.button_up.connect(_release_action.bind(action))
	grid.add_child(button)

func _press_action(action: String) -> void:
	Input.action_press(action)

func _release_action(action: String) -> void:
	Input.action_release(action)
