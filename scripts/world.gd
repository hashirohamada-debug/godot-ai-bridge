extends Node3D
## Arena IO em terceira pessoa: preserva o controlador original e adiciona coleta,
## crescimento, rivais locais, ranking e controles touch independentes.

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ARENA_RADIUS := 62.0
const PELLET_COUNT := 150
const BOT_COUNT := 9
const JOYSTICK_RADIUS := 48.0

var player_ref: CharacterBody3D
var bots: Array[Node3D] = []
var pellets: Array[Node3D] = []
var inactive_pellets: Array[Node3D] = []
var joystick_finger := -1
var camera_finger := -1
var camera_last_position := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var camera_base: Panel
var camera_knob: Panel
var joystick_default_position := Vector2.ZERO
var camera_default_position := Vector2.ZERO
var score := 0
var player_level := 1
var xp := 0
var xp_next := 35
var hud_score: Label
var hud_level: Label
var hud_target: Label
var hud_rank: Label
var hud_hint: Label
var dissolve_button: Button
var nearest_pellet: Node3D
var nearest_distance := INF
var arena_material: StandardMaterial3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_setup_input_map()
	_setup_environment()
	_create_arena()
	_create_player()
	_load_progress()
	_create_pellets()
	_create_bots()
	_create_mobile_controls()
	_update_hud()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player_ref):
		return
	var p := player_ref.global_position
	var flat := Vector2(p.x, p.z)
	if flat.length() > ARENA_RADIUS - 1.4:
		var clamped := flat.normalized() * (ARENA_RADIUS - 1.4)
		player_ref.global_position.x = clamped.x
		player_ref.global_position.z = clamped.y
		if player_ref.velocity.x * clamped.x + player_ref.velocity.z * clamped.y > 0.0:
			player_ref.velocity.x *= -0.22
			player_ref.velocity.z *= -0.22
	nearest_pellet = null
	nearest_distance = INF
	for i in range(pellets.size() - 1, -1, -1):
		var pellet := pellets[i]
		if not is_instance_valid(pellet):
			pellets.remove_at(i)
			continue
		pellet.rotate_y(delta * 1.2)
		pellet.position.y = 0.85 + sin(float(Time.get_ticks_msec()) * 0.002 + float(i)) * 0.12
		var d := player_ref.global_position.distance_to(pellet.global_position)
		if d < nearest_distance:
			nearest_distance = d
			nearest_pellet = pellet
		if d < _player_radius() + 0.85:
			_collect_pellet(pellet)
	for bot in bots:
		if not is_instance_valid(bot):
			continue
		var phase := float(bot.get_meta("phase", 0.0))
		var speed := float(bot.get_meta("speed", 2.0))
		var target := Vector3(cos(phase + Time.get_ticks_msec() * 0.00012) * 30.0, 0.0, sin(phase + Time.get_ticks_msec() * 0.00012) * 30.0)
		var direction := target - bot.position
		direction.y = 0.0
		if direction.length() > 0.1:
			bot.position += direction.normalized() * speed * delta
			bot.look_at(Vector3(target.x, bot.position.y, target.z), Vector3.UP)
		bot.position.y = 0.05 + sin(Time.get_ticks_msec() * 0.003 + phase) * 0.08
		var rival_distance := player_ref.global_position.distance_to(bot.global_position)
		if rival_distance < _player_radius() + 0.85:
			var rival_level := int(bot.get_meta("level", 1))
			if player_level >= rival_level:
				var reward := rival_level * 18
				score += reward
				_add_xp(reward)
				var angle := rng.randf_range(0.0, TAU)
				var radius := rng.randf_range(24.0, ARENA_RADIUS - 8.0)
				bot.position = Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
				bot.set_meta("level", rng.randi_range(1, maxi(2, player_level + 2)))
				bot.set_meta("phase", angle)
				var rival_visual := bot.get_child(0) as MeshInstance3D
				if is_instance_valid(rival_visual):
					var rival_scale := 0.72 + float(int(bot.get_meta("level"))) * 0.055
					rival_visual.scale = Vector3.ONE * rival_scale
				_save_progress()
				if is_instance_valid(hud_target):
					hud_target.text = "RIVAL ABSORVIDO  +%d MASSA" % reward
			else:
				var escape := player_ref.global_position - bot.global_position
				escape.y = 0.0
				if escape.length_squared() > 0.001:
					escape = escape.normalized()
					player_ref.velocity.x += escape.x * 7.0
					player_ref.velocity.z += escape.z * 7.0
				if is_instance_valid(hud_target):
					hud_target.text = "RIVAL MAIOR! FUJA E COLETE ORBES"
	_update_hud()

func _setup_input_map() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "jump", "sprint", "morph"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("morph", KEY_M)

func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#10233b")
	sky_mat.sky_horizon_color = Color("#47718a")
	sky_mat.ground_bottom_color = Color("#101a20")
	sky_mat.ground_horizon_color = Color("#253b42")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9bb7c8")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#294453")
	env.fog_density = 0.006
	env.glow_enabled = true
	env.glow_intensity = 0.28
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _mat(color: Color, roughness := 0.82, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _create_arena() -> void:
	var floor := MeshInstance3D.new()
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = ARENA_RADIUS
	floor_mesh.bottom_radius = ARENA_RADIUS
	floor_mesh.height = 1.2
	floor.mesh = floor_mesh
	floor.position.y = -0.65
	arena_material = _mat(Color("#182b35"))
	floor.material_override = arena_material
	add_child(floor)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = ARENA_RADIUS - 0.5
	ring_mesh.outer_radius = ARENA_RADIUS + 0.35
	ring.mesh = ring_mesh
	ring.position.y = 0.08
	ring.material_override = _mat(Color("#25c5d8"), 0.35, 1.2)
	add_child(ring)
	var inner_ring := MeshInstance3D.new()
	var inner_mesh := TorusMesh.new()
	inner_mesh.inner_radius = 24.7
	inner_mesh.outer_radius = 25.0
	inner_ring.mesh = inner_mesh
	inner_ring.position.y = 0.025
	inner_ring.material_override = _mat(Color("#376d7d"), 0.6, 0.18)
	add_child(inner_ring)
	# Marcos de arena ajudam a ler escala e direção sem poluir o centro.
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		var pillar := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.45
		mesh.bottom_radius = 0.72
		mesh.height = rng.randf_range(2.0, 5.0)
		pillar.mesh = mesh
		pillar.position = Vector3(cos(angle) * 56.0, mesh.height * 0.5, sin(angle) * 56.0)
		pillar.material_override = _mat(Color("#29434d"))
		add_child(pillar)
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var marker := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 0.05, 2.2)
		marker.mesh = mesh
		marker.position = Vector3(cos(angle) * 48.0, 0.015, sin(angle) * 48.0)
		marker.rotation.y = -angle
		marker.material_override = _mat(Color("#39717c"))
		add_child(marker)

func _create_player() -> void:
	player_ref = CharacterBody3D.new()
	player_ref.name = "Player"
	player_ref.set_script(PLAYER_SCRIPT)
	player_ref.position = Vector3(0.0, 0.2, 0.0)
	add_child(player_ref)

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load("user://bio_arena_progress.cfg") != OK:
		return
	score = maxi(0, int(config.get_value("progress", "score", 0)))
	player_level = clampi(int(config.get_value("progress", "level", 1)), 1, 50)
	xp = maxi(0, int(config.get_value("progress", "xp", 0)))
	xp_next = 35 + player_level * 13
	if xp >= xp_next:
		xp = xp_next - 1
	if is_instance_valid(player_ref):
		player_ref.call("set_growth_level", player_level)
		var saved_skin := clampi(int(config.get_value("appearance", "skin", 0)), 0, 5)
		for i in range(saved_skin):
			player_ref.call("cycle_skin")
		var saved_form := clampi(int(config.get_value("appearance", "form", 0)), 0, 4)
		for i in range(saved_form):
			player_ref.call("cycle_form")

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "score", score)
	config.set_value("progress", "level", player_level)
	config.set_value("progress", "xp", xp)
	if is_instance_valid(player_ref):
		config.set_value("appearance", "skin", int(player_ref.get("skin_index")))
		config.set_value("appearance", "form", int(player_ref.get("current_form")))
	config.save("user://bio_arena_progress.cfg")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_progress()
	elif what == NOTIFICATION_WM_SIZE_CHANGED and is_instance_valid(joystick_base):
		_update_touch_positions()

func _create_pellets() -> void:
	for i in range(PELLET_COUNT):
		_spawn_pellet()

func _spawn_pellet() -> void:
	var pellet: Node3D
	if not inactive_pellets.is_empty():
		pellet = inactive_pellets.pop_back()
		pellet.visible = true
		pellet.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		pellet = Node3D.new()
		pellet.name = "BioOrb"
		add_child(pellet)
	var tier := rng.randi_range(1, 4)
	var radius := 0.22 + float(tier) * 0.075
	var colors := [Color("#62e6d0"), Color("#70c7ff"), Color("#d18aff"), Color("#ffbd68")]
	var orb := pellet.get_node_or_null("Orb") as MeshInstance3D
	if orb == null:
		orb = MeshInstance3D.new()
		orb.name = "Orb"
		orb.mesh = SphereMesh.new()
		pellet.add_child(orb)
	var mesh := orb.mesh as SphereMesh
	mesh.radius = radius
	mesh.height = radius * 2.0
	orb.material_override = _mat(colors[tier - 1], 0.28, 1.0)
	var halo := pellet.get_node_or_null("Halo") as MeshInstance3D
	if halo == null:
		halo = MeshInstance3D.new()
		halo.name = "Halo"
		halo.mesh = TorusMesh.new()
		pellet.add_child(halo)
	var halo_mesh := halo.mesh as TorusMesh
	halo_mesh.inner_radius = radius * 1.18
	halo_mesh.outer_radius = radius * 1.28
	halo.material_override = _mat(colors[tier - 1], 0.35, 0.65)
	var angle := rng.randf_range(0.0, TAU)
	var distance := sqrt(rng.randf()) * (ARENA_RADIUS - 7.0)
	pellet.position = Vector3(cos(angle) * distance, 0.85, sin(angle) * distance)
	pellet.set_meta("xp", 4 + tier * 3)
	pellet.set_meta("tier", tier)
	pellets.append(pellet)

func _collect_pellet(pellet: Node3D) -> void:
	var gained := int(pellet.get_meta("xp", 5))
	pellets.erase(pellet)
	pellet.visible = false
	pellet.process_mode = Node.PROCESS_MODE_DISABLED
	pellet.position = Vector3(0.0, -1000.0, 0.0)
	inactive_pellets.append(pellet)
	score += gained
	_add_xp(gained)
	_spawn_pellet()
	_save_progress()
	_update_hud()

func _add_xp(gained: int) -> void:
	xp += gained
	while xp >= xp_next:
		xp -= xp_next
		player_level += 1
		xp_next = 35 + player_level * 13
		if is_instance_valid(player_ref):
			player_ref.call("set_growth_level", player_level)
			player_ref.call("play_absorb_feedback")
		_spawn_level_burst()

func _spawn_level_burst() -> void:
	if not is_instance_valid(player_ref):
		return
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.8
	mesh.outer_radius = 0.95
	ring.mesh = mesh
	ring.global_position = player_ref.global_position + Vector3.UP * 0.4
	ring.material_override = _mat(Color("#53f4dc"), 0.25, 1.8)
	add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3.ONE * 3.5, 0.45)
	tween.parallel().tween_property(ring, "transparency", 1.0, 0.45)
	tween.tween_callback(ring.queue_free)

func _create_bots() -> void:
	var names := ["MANTA", "NEX", "VOID", "KRAKEN", "PIX", "RIFT", "ECHO", "MORPH", "ZETA"]
	var colors := [Color("#ff6b79"), Color("#ffad55"), Color("#a78bfa"), Color("#70a8ff"), Color("#f16fc4")]
	for i in range(BOT_COUNT):
		var bot := Node3D.new()
		bot.name = "Rival_" + names[i]
		var body := MeshInstance3D.new()
		var body_mesh := SphereMesh.new()
		body_mesh.radius = 0.62
		body_mesh.height = 1.5
		body.mesh = body_mesh
		body.scale = Vector3(0.85, 1.1, 0.85)
		body.material_override = _mat(colors[i % colors.size()], 0.32, 0.28)
		bot.add_child(body)
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.12
		eye_mesh.height = 0.12
		eye.mesh = eye_mesh
		eye.position = Vector3(0.0, 0.28, -0.52)
		eye.material_override = _mat(Color("#f5ffff"), 0.2, 0.8)
		bot.add_child(eye)
		var angle := TAU * float(i) / float(BOT_COUNT)
		bot.position = Vector3(cos(angle) * 25.0, 0.0, sin(angle) * 25.0)
		bot.set_meta("phase", angle)
		bot.set_meta("speed", rng.randf_range(1.4, 2.8))
		bot.set_meta("display_name", names[i])
		bot.set_meta("level", rng.randi_range(1, 8))
		add_child(bot)
		bots.append(bot)

func _player_radius() -> float:
	return 0.65 + float(player_level - 1) * 0.035

func _update_hud() -> void:
	if is_instance_valid(hud_score):
		hud_score.text = "MASSA  %d" % score
	if is_instance_valid(hud_level):
		hud_level.text = "NÍVEL %d   •   %d / %d XP" % [player_level, xp, xp_next]
	if is_instance_valid(hud_target):
		if is_instance_valid(nearest_pellet):
			hud_target.text = "ORBE PRÓXIMO  •  %dm" % int(nearest_distance)
		else:
			hud_target.text = "EXPLORE A ARENA E ABSORVA BIO-ORbes"
	if is_instance_valid(hud_rank):
		var rank := 1
		for bot in bots:
			if is_instance_valid(bot) and int(bot.get_meta("level", 1)) > player_level:
				rank += 1
		hud_rank.text = "RANK  #%d / %d" % [rank, BOT_COUNT + 1]

func _create_mobile_controls() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	joystick_base = _make_joystick(layer, "MoveJoystick", Color("#37d9cf"))
	camera_base = _make_joystick(layer, "LookJoystick", Color("#8c9dff"))
	joystick_knob = _make_knob(joystick_base, Color("#d5fffa"))
	camera_knob = _make_knob(camera_base, Color("#e1e5ff"))
	var title := Label.new()
	title.text = "BIO//ARENA"
	title.position = Vector2(18, 14)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("#d8ffff"))
	layer.add_child(title)
	hud_rank = _make_label(layer, "RANK  #1 / 10", Vector2(-170, 14), Vector2(150, 28), HORIZONTAL_ALIGNMENT_RIGHT, 15, Color("#ffe09a"))
	hud_score = _make_label(layer, "MASSA  0", Vector2(18, 43), Vector2(170, 26), HORIZONTAL_ALIGNMENT_LEFT, 14, Color("#65f0db"))
	hud_level = _make_label(layer, "NÍVEL 1   •   0 / 48 XP", Vector2(18, 68), Vector2(230, 24), HORIZONTAL_ALIGNMENT_LEFT, 12, Color("#d6e7f1"))
	hud_target = _make_label(layer, "COLETE BIO-ORbes", Vector2(18, 96), Vector2(270, 24), HORIZONTAL_ALIGNMENT_LEFT, 11, Color("#b8d0dc"))
	_make_touch_button(layer, "PULAR", Vector2(-105, 112), Vector2(88, 46), Color("#57b9ff"), Callable())
	_make_touch_button(layer, "CORRER", Vector2(-205, 112), Vector2(88, 42), Color("#e6a64d"), Callable())
	_make_touch_button(layer, "FORMA", Vector2(-105, 162), Vector2(88, 42), Color("#9e83ff"), _on_form_pressed)
	_make_touch_button(layer, "SKIN", Vector2(-205, 162), Vector2(88, 42), Color("#49d8b9"), _on_skin_pressed)
	_make_touch_button(layer, "ABSORVER", Vector2(-105, 212), Vector2(88, 42), Color("#55dca0"), _on_absorb_pressed)
	dissolve_button = _make_touch_button(layer, "METAMORFOSE", Vector2(-205, 262), Vector2(188, 38), Color("#d77fff"), _on_morph_pressed)
	_update_touch_positions()

func _make_label(layer: CanvasLayer, value: String, pos: Vector2, min_size: Vector2, align: int, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.custom_minimum_size = min_size
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	layer.add_child(label)
	return label

func _make_joystick(layer: CanvasLayer, node_name: String, accent: Color) -> Panel:
	var base := Panel.new()
	base.name = node_name
	base.size = Vector2(142, 142)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.075, 0.58)
	style.set_corner_radius_all(71)
	style.set_border_width_all(2)
	style.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	base.add_theme_stylebox_override("panel", style)
	layer.add_child(base)
	return base

func _make_knob(base: Panel, color: Color) -> Panel:
	var knob := Panel.new()
	knob.size = Vector2(58, 58)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.9)
	style.set_corner_radius_all(29)
	style.set_border_width_all(2)
	style.border_color = Color.WHITE
	knob.add_theme_stylebox_override("panel", style)
	base.add_child(knob)
	knob.position = (base.size - knob.size) * 0.5
	return knob

func _make_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, size: Vector2, accent: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = size
	button.size = size
	button.position = offset
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.position = offset
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", Color("#f1fbff"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.055, 0.075, 0.9)
	normal.set_border_width_all(2)
	normal.border_color = accent
	normal.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.55)
	button.add_theme_stylebox_override("pressed", pressed)
	if caption == "PULAR":
		button.button_down.connect(_press_action.bind("jump"))
		button.button_up.connect(_release_action.bind("jump"))
	elif caption == "CORRER":
		button.button_down.connect(_press_action.bind("sprint"))
		button.button_up.connect(_release_action.bind("sprint"))
	elif callback.is_valid():
		button.pressed.connect(callback)
	layer.add_child(button)
	return button

func _update_touch_positions() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	joystick_base.position = Vector2(22.0, viewport_size.y - 164.0)
	camera_base.position = Vector2(viewport_size.x - 164.0, viewport_size.y - 164.0)
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	camera_knob.position = (camera_base.size - camera_knob.size) * 0.5
	joystick_default_position = joystick_base.position
	camera_default_position = camera_base.position

func _unhandled_input(event: InputEvent) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < viewport_size.x * 0.48 and event.position.y > viewport_size.y * 0.42 and joystick_finger == -1:
				joystick_finger = event.index
				_update_move_stick(event.position)
			elif event.position.x > viewport_size.x * 0.52 and event.position.y > viewport_size.y * 0.38 and camera_finger == -1:
				camera_finger = event.index
				camera_last_position = event.position
				_update_look_stick(event.position)
		else:
			if event.index == joystick_finger:
				joystick_finger = -1
				_reset_move_stick()
			if event.index == camera_finger:
				camera_finger = -1
				_reset_look_stick()
	elif event is InputEventScreenDrag:
		if event.index == joystick_finger:
			_update_move_stick(event.position)
		elif event.index == camera_finger:
			_rotate_camera(event.position - camera_last_position)
			camera_last_position = event.position
			_update_look_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		camera_finger = -2 if event.pressed else -1
		camera_last_position = event.position
	elif event is InputEventMouseMotion and camera_finger == -2:
		_rotate_camera(event.position - camera_last_position)
		camera_last_position = event.position

func _update_move_stick(position: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var offset := position - center
	if offset.length() > JOYSTICK_RADIUS:
		offset = offset.normalized() * JOYSTICK_RADIUS
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset
	var strength := offset / JOYSTICK_RADIUS
	if strength.length() < 0.12:
		strength = Vector2.ZERO
	_set_move_action("move_right", maxf(strength.x, 0.0))
	_set_move_action("move_left", maxf(-strength.x, 0.0))
	_set_move_action("move_back", maxf(strength.y, 0.0))
	_set_move_action("move_forward", maxf(-strength.y, 0.0))

func _set_move_action(action: String, amount: float) -> void:
	if amount > 0.04:
		Input.action_press(action, amount)
	else:
		Input.action_release(action)

func _reset_move_stick() -> void:
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action)

func _update_look_stick(position: Vector2) -> void:
	var center := camera_base.global_position + camera_base.size * 0.5
	var offset := position - center
	if offset.length() > JOYSTICK_RADIUS:
		offset = offset.normalized() * JOYSTICK_RADIUS
	camera_knob.position = (camera_base.size - camera_knob.size) * 0.5 + offset

func _reset_look_stick() -> void:
	camera_knob.position = (camera_base.size - camera_knob.size) * 0.5

func _rotate_camera(delta_position: Vector2) -> void:
	if is_instance_valid(player_ref):
		player_ref.call("rotate_camera", delta_position)

func _add_key(action: String, key: Key) -> void:
	var input_event := InputEventKey.new()
	input_event.physical_keycode = key
	InputMap.action_add_event(action, input_event)

func _on_absorb_pressed() -> void:
	if is_instance_valid(nearest_pellet) and nearest_distance < 4.0:
		_collect_pellet(nearest_pellet)
	elif is_instance_valid(hud_target):
		hud_target.text = "APROXIME-SE DO ORBE PARA ABSORVER"

func _on_form_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("cycle_form")

func _on_skin_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("cycle_skin")

func _on_morph_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("transform_into_looked_at_object")

func _press_action(action: String) -> void:
	Input.action_press(action)

func _release_action(action: String) -> void:
	Input.action_release(action)
