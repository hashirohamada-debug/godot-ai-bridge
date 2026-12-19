extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const MOBILE_JOYSTICK_SCRIPT = preload("res://addons/touch_controls_pro/VirtualJoystick.gd")

var player_ref: Node
var joystick_finger := -1
var camera_finger := -1
var joystick_origin := Vector2.ZERO
var camera_last_position := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var camera_joystick_base: Panel
var camera_joystick_knob: Panel
var mobile_joystick: Control
var camera_sensitivity := 0.0042
var joystick_default_position := Vector2(24, 24)
var joystick_radius := 66.0
var collected_cores: int = 0
var core_label: Label
var mission_label: Label
var extraction_ring: MeshInstance3D
var shard_nodes: Array[Node3D] = []
var extraction_open: bool = false
var absorb_nodes: Array[Node3D] = []
var player_level: int = 1
var player_xp: int = 0
var xp_to_next: int = 40
var progression_label: Label
var target_label: Label
var nearest_absorbable: Node3D
var nearest_distance: float = INF

func _ready() -> void:
	_setup_environment()
	_create_ground()
	_create_player()
	_create_open_world()
	_create_absorbables()
	_create_mobile_controls()
	_apply_retro_3d_style()
	_update_joystick_default_position()

func _process(delta: float) -> void:
	var tick: float = float(Time.get_ticks_msec()) * 0.001
	nearest_absorbable = null
	nearest_distance = INF
	if is_instance_valid(player_ref):
		for i in range(absorb_nodes.size() - 1, -1, -1):
			var item := absorb_nodes[i]
			if not is_instance_valid(item):
				absorb_nodes.remove_at(i)
				continue
			item.rotation.y += delta * 0.18
			var bob := float(item.get_meta("bob", 0.0))
			item.position.y = bob + sin(tick * 1.8 + float(i)) * 0.035
			var distance: float = player_ref.global_position.distance_to(item.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_absorbable = item
	_update_absorption_hud()

func _setup_environment() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.12, 0.22)
	sky_material.sky_horizon_color = Color(0.42, 0.58, 0.66)
	sky_material.ground_bottom_color = Color(0.035, 0.055, 0.06)
	sky_material.ground_horizon_color = Color(0.20, 0.28, 0.27)
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.88)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.40, 0.55, 0.58)
	env.fog_density = 0.004
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_strength = 0.72
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

func _apply_retro_3d_style() -> void:
	# Visual retro 3D: materiais foscos, amostragem pixelada e texturas pequenas.
	var nodes: Array[Node] = []
	_collect_visual_nodes(self, nodes)
	for node in nodes:
		if node is GeometryInstance3D:
			var visual := node as GeometryInstance3D
			var material := visual.material_override as StandardMaterial3D
			if material != null:
				material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
				material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				material.roughness = 1.0
				material.metallic = 0.0
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				material.disable_receive_shadows = false

func _collect_visual_nodes(node: Node, output: Array[Node]) -> void:
	for child in node.get_children():
		output.append(child)
		_collect_visual_nodes(child, output)

func _create_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(1200, 1200)
	mesh.subdivide_width = 48
	mesh.subdivide_depth = 48
	ground.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.31, 0.19)
	material.roughness = 0.96
	material.metallic = 0.02
	material.albedo_texture = _make_retro_ground_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = Vector3(18, 18, 1)
	ground.material_override = material
	ground.position.y = -0.08
	add_child(ground)
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1200, 0.2, 1200)
	collision.shape = shape
	collision.position.y = -0.1
	floor_body.add_child(collision)
	add_child(floor_body)

func _make_retro_ground_texture() -> Texture2D:
	# Textura 32x32 com manchas em blocos, repetida no terreno.
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var n := int((x * 17 + y * 29 + x * y * 5) % 7)
			var color := Color(0.16, 0.25, 0.13)
			if n == 0 or n == 4:
				color = Color(0.23, 0.32, 0.16)
			elif n == 2:
				color = Color(0.12, 0.20, 0.11)
			elif n == 6:
				color = Color(0.29, 0.31, 0.17)
			image.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(image)
	return texture

func _create_ground_scatter() -> void:
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.20, 0.24, 0.22)
	rock_material.roughness = 1.0
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.10, 0.25, 0.12)
	grass_material.roughness = 0.95
	for i in range(95):
		var x := float((i * 23) % 83) - 41.0
		var z := float((i * 31) % 83) - 41.0
		if Vector2(x - 12.0, z - 9.0).length() < 13.0 or Vector2(x, z).length() < 5.0:
			continue
		var prop := MeshInstance3D.new()
		if i % 3 == 0:
			var rock := SphereMesh.new()
			rock.radius = 0.22 + float(i % 4) * 0.07
			rock.height = rock.radius * 1.35
			prop.mesh = rock
			prop.material_override = rock_material
			prop.position = Vector3(x, rock.radius * 0.55, z)
			prop.scale = Vector3(1.25, 0.75, 0.9)
			prop.name = "Pedra_%02d" % i
		else:
			var tuft := PrismMesh.new()
			tuft.size = Vector3(0.16, 0.55 + float(i % 4) * 0.08, 0.16)
			prop.mesh = tuft
			prop.material_override = grass_material
			prop.position = Vector3(x, 0.25, z)
			prop.rotation.y = float(i) * 0.73
			prop.name = "Vegetacao_%02d" % i
		add_child(prop)

func _create_water() -> void:
	var water := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(22, 16)
	mesh.subdivide_width = 24
	mesh.subdivide_depth = 18
	water.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.30, 0.43, 0.9)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.24
	material.roughness = 0.12
	material.clearcoat_enabled = true
	material.clearcoat = 0.72
	material.emission_enabled = true
	material.emission = Color(0.01, 0.08, 0.12)
	water.material_override = material
	water.position = Vector3(12, 0.035, 9)
	add_child(water)
	var shore := MeshInstance3D.new()
	var shore_mesh := TorusMesh.new()
	shore_mesh.inner_radius = 10.4
	shore_mesh.outer_radius = 11.0
	shore.mesh = shore_mesh
	shore.scale = Vector3(1.0, 0.12, 0.72)
	shore.position = Vector3(12, 0.02, 9)
	var shore_material := StandardMaterial3D.new()
	shore_material.albedo_color = Color(0.38, 0.36, 0.25)
	shore_material.roughness = 1.0
	shore.material_override = shore_material
	add_child(shore)

func _create_trees() -> void:
	for i in range(30):
		var x := float((i * 17) % 75) - 37.0
		var z := float((i * 29) % 75) - 37.0
		if Vector2(x - 12.0, z - 9.0).length() < 15.0:
			continue
		var tree := Node3D.new()
		tree.name = "Árvore_%02d" % i
		tree.position = Vector3(x, 0, z)
		add_child(tree)
		var trunk := MeshInstance3D.new()
		trunk.name = "Tronco"
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.20
		trunk_mesh.bottom_radius = 0.36
		trunk_mesh.height = 2.7
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.35
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.19, 0.105, 0.065)
		bark.roughness = 0.94
		trunk.material_override = bark
		tree.add_child(trunk)
		var leaf_material := StandardMaterial3D.new()
		leaf_material.albedo_color = Color(0.055, 0.22 + float(i % 4) * 0.035, 0.12)
		leaf_material.roughness = 0.88
		for cluster in range(5):
			var leaves := MeshInstance3D.new()
			leaves.name = "Copa_%d" % cluster
			var leaves_mesh := SphereMesh.new()
			leaves_mesh.radius = 0.92 if cluster == 0 else 0.68
			leaves_mesh.height = 1.5 if cluster == 0 else 1.1
			leaves.mesh = leaves_mesh
			var angle := float(cluster) * TAU / 4.0
			if cluster == 0:
				leaves.position = Vector3(0, 3.15, 0)
			else:
				leaves.position = Vector3(cos(angle) * 0.62, 2.75 + float(cluster % 2) * 0.24, sin(angle) * 0.62)
			leaves.material_override = leaf_material
			tree.add_child(leaves)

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

func _create_arena_boundaries() -> void:
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.075, 0.095, 0.11)
	wall_material.roughness = 1.0
	_add_boundary_wall(Vector3(0, 1.5, -32), Vector3(64, 3, 1), wall_material)
	_add_boundary_wall(Vector3(0, 1.5, 32), Vector3(64, 3, 1), wall_material)
	_add_boundary_wall(Vector3(-32, 1.5, 0), Vector3(1, 3, 64), wall_material)
	_add_boundary_wall(Vector3(32, 1.5, 0), Vector3(1, 3, 64), wall_material)

func _add_boundary_wall(wall_position: Vector3, wall_size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = wall_position
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = wall_size
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = wall_size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_shards() -> void:
	var positions: Array[Vector3] = [
		Vector3(-12, 0, -10),
		Vector3(13, 0, -9),
		Vector3(-10, 0, 16)
	]
	for i in range(positions.size()):
		var shard := Area3D.new()
		shard.name = "Nucleo_%d" % (i + 1)
		shard.position = positions[i]
		shard.collision_layer = 0
		shard.collision_mask = 1
		var collision := CollisionShape3D.new()
		var sphere_shape := SphereShape3D.new()
		sphere_shape.radius = 1.25
		collision.shape = sphere_shape
		collision.position.y = 0.9
		shard.add_child(collision)

		var crystal := MeshInstance3D.new()
		var crystal_mesh := SphereMesh.new()
		crystal_mesh.radius = 0.48
		crystal_mesh.height = 0.96
		crystal.mesh = crystal_mesh
		crystal.position.y = 0.9
		var crystal_material := StandardMaterial3D.new()
		crystal_material.albedo_color = Color(0.08, 0.72, 0.9)
		crystal_material.emission_enabled = true
		crystal_material.emission = Color(0.025, 0.42, 0.72)
		crystal_material.emission_energy_multiplier = 1.8
		crystal_material.metallic = 0.25
		crystal_material.roughness = 0.28
		crystal.material_override = crystal_material
		shard.add_child(crystal)

		var orbit := MeshInstance3D.new()
		var orbit_mesh := TorusMesh.new()
		orbit_mesh.inner_radius = 0.62
		orbit_mesh.outer_radius = 0.68
		orbit.mesh = orbit_mesh
		orbit.position.y = 0.9
		var orbit_material := StandardMaterial3D.new()
		orbit_material.albedo_color = Color(0.18, 0.8, 0.95)
		orbit_material.emission_enabled = true
		orbit_material.emission = Color(0.04, 0.35, 0.55)
		orbit.material_override = orbit_material
		shard.add_child(orbit)

		shard.body_entered.connect(_on_shard_body_entered.bind(shard))
		add_child(shard)
		shard_nodes.append(shard)

func _on_shard_body_entered(body: Node3D, shard: Area3D) -> void:
	if body != player_ref or not is_instance_valid(shard):
		return
	shard_nodes.erase(shard)
	shard.queue_free()
	collected_cores = mini(collected_cores + 1, 3)
	if is_instance_valid(core_label):
		core_label.text = "NÚCLEOS  %d / 3" % collected_cores
	if is_instance_valid(player_ref):
		player_ref.call("play_absorb_feedback")
	if collected_cores >= 3:
		extraction_open = true
		if is_instance_valid(mission_label):
			mission_label.text = "PORTAL ATIVO: alcance a extração"
		if is_instance_valid(extraction_ring):
			var portal_material := extraction_ring.material_override as StandardMaterial3D
			if portal_material != null:
				portal_material.albedo_color = Color(0.12, 0.95, 0.48)
				portal_material.emission = Color(0.04, 0.85, 0.28)
	else:
		if is_instance_valid(mission_label):
			mission_label.text = "NÚCLEO ABSORVIDO — continue explorando"

func _create_extraction_portal() -> void:
	var portal := Area3D.new()
	portal.name = "ExtractionPortal"
	portal.position = Vector3(0, 0, -25)
	portal.collision_layer = 0
	portal.collision_mask = 1
	var collision := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 2.1
	cylinder.height = 3.2
	collision.shape = cylinder
	collision.position.y = 1.5
	portal.add_child(collision)

	extraction_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.45
	ring_mesh.outer_radius = 1.72
	extraction_ring.mesh = ring_mesh
	extraction_ring.rotation.x = PI * 0.5
	extraction_ring.position.y = 1.55
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.08, 0.24, 0.34)
	ring_material.emission_enabled = true
	ring_material.emission = Color(0.02, 0.12, 0.2)
	ring_material.emission_energy_multiplier = 1.4
	extraction_ring.material_override = ring_material
	portal.add_child(extraction_ring)
	portal.body_entered.connect(_on_extraction_body_entered)
	add_child(portal)

func _on_extraction_body_entered(body: Node3D) -> void:
	if body != player_ref:
		return
	if extraction_open:
		if is_instance_valid(mission_label):
			mission_label.text = "BETA CONCLUÍDA — EXTRAÇÃO REALIZADA"
	else:
		if is_instance_valid(mission_label):
			mission_label.text = "EXTRAÇÃO BLOQUEADA — faltam núcleos"


func _create_open_world() -> void:
	# Mapa amplo sem muralhas: clareiras, bosque, lago e marcos distantes.
	_create_water()
	_create_trees()
	_create_animals()
	_create_ground_scatter()
	_create_car()
	var ridge_material := StandardMaterial3D.new()
	ridge_material.albedo_color = Color(0.22, 0.27, 0.25)
	ridge_material.roughness = 1.0
	for i in range(18):
		var ridge := MeshInstance3D.new()
		var rock := SphereMesh.new()
		rock.radius = 7.0 + float(i % 5) * 2.2
		rock.height = rock.radius * 1.25
		ridge.mesh = rock
		ridge.scale = Vector3(1.8, 0.9, 1.1)
		ridge.position = Vector3(float((i * 137) % 900) - 450.0, rock.radius * 0.45 - 1.0, float((i * 211) % 900) - 450.0)
		ridge.material_override = ridge_material
		ridge.name = "Montanha_Distante_%02d" % i
		add_child(ridge)

func _create_absorbables() -> void:
	# Objetos organizados por tamanho; cada região oferece uma progressão de escala.
	var rng := RandomNumberGenerator.new()
	rng.seed = 740219
	var tiers := [
		{"name":"FRAGMENTO", "tier":1, "xp":8, "count":44, "radius":0.20, "color":Color(0.42,0.68,0.78)},
		{"name":"PEDRA", "tier":2, "xp":18, "count":34, "radius":0.48, "color":Color(0.48,0.49,0.43)},
		{"name":"ARBUSTO", "tier":3, "xp":32, "count":25, "radius":0.82, "color":Color(0.18,0.48,0.20)},
		{"name":"ÁRVORE", "tier":4, "xp":55, "count":18, "radius":1.65, "color":Color(0.12,0.34,0.16)},
		{"name":"ROCHA GIGANTE", "tier":5, "xp":90, "count":12, "radius":3.2, "color":Color(0.36,0.39,0.38)},
		{"name":"ESTRUTURA", "tier":6, "xp":150, "count":7, "radius":5.0, "color":Color(0.45,0.34,0.23)},
		{"name":"NÚCLEO DO MUNDO", "tier":7, "xp":500, "count":1, "radius":14.0, "color":Color(0.12,0.58,0.82)}
	]
	for tier_data in tiers:
		for i in range(int(tier_data["count"])):
			var item := Node3D.new()
			item.name = "%s_T%d_%02d" % [tier_data["name"], int(tier_data["tier"]), i]
			var angle := rng.randf_range(0.0, TAU)
			var distance := rng.randf_range(12.0, 390.0)
			if int(tier_data["tier"]) == 7:
				item.position = Vector3(470.0, 0.0, -470.0)
			else:
				item.position = Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
			item.set_meta("tier", int(tier_data["tier"]))
			item.set_meta("xp", int(tier_data["xp"]))
			item.set_meta("display_name", str(tier_data["name"]))
			item.set_meta("bob", 0.04 if int(tier_data["tier"]) <= 2 else 0.0)
			var visual := MeshInstance3D.new()
			var material := StandardMaterial3D.new()
			material.albedo_color = tier_data["color"]
			material.roughness = 0.94
			visual.material_override = material
			match int(tier_data["tier"]):
				1:
					var fragment_mesh := BoxMesh.new()
					fragment_mesh.size = Vector3.ONE * 0.38
					visual.mesh = fragment_mesh
					visual.rotation_degrees = Vector3(18, 24, 12)
				2:
					var stone_mesh := SphereMesh.new()
					stone_mesh.radius = 0.48
					stone_mesh.height = 0.86
					visual.mesh = stone_mesh
					visual.position.y = 0.45
				3:
					var bush_mesh := SphereMesh.new()
					bush_mesh.radius = 0.82
					bush_mesh.height = 1.2
					visual.mesh = bush_mesh
					visual.scale = Vector3(1.1, 0.8, 1.1)
					visual.position.y = 0.65
				4:
					var trunk := MeshInstance3D.new()
					var trunk_mesh := CylinderMesh.new()
					trunk_mesh.top_radius = 0.22
					trunk_mesh.bottom_radius = 0.38
					trunk_mesh.height = 2.8
					trunk.mesh = trunk_mesh
					trunk.position.y = 1.4
					trunk.material_override = material
					item.add_child(trunk)
					var crown := MeshInstance3D.new()
					var crown_mesh := SphereMesh.new()
					crown_mesh.radius = 1.25
					crown_mesh.height = 2.1
					crown.mesh = crown_mesh
					crown.position.y = 3.0
					crown.material_override = material
					item.add_child(crown)
				5:
					var giant_rock_mesh := SphereMesh.new()
					giant_rock_mesh.radius = 3.2
					giant_rock_mesh.height = 4.0
					visual.mesh = giant_rock_mesh
					visual.position.y = 1.7
				6:
					var structure_mesh := BoxMesh.new()
					structure_mesh.size = Vector3(5.0, 4.0, 5.0)
					visual.mesh = structure_mesh
					visual.position.y = 2.0
				7:
					var planet_mesh := SphereMesh.new()
					planet_mesh.radius = 14.0
					planet_mesh.height = 28.0
					visual.mesh = planet_mesh
					visual.position.y = 14.0
					var glow_material := material.duplicate() as StandardMaterial3D
					glow_material.emission_enabled = true
					glow_material.emission = Color(0.04, 0.34, 0.62)
					glow_material.emission_energy_multiplier = 1.6
					visual.material_override = glow_material
			if visual.mesh != null:
				item.add_child(visual)
			add_child(item)
			absorb_nodes.append(item)

func _update_absorption_hud() -> void:
	if is_instance_valid(progression_label):
		progression_label.text = "NÍVEL %d  |  XP %d / %d" % [player_level, player_xp, xp_to_next]
	if not is_instance_valid(target_label):
		return
	if not is_instance_valid(nearest_absorbable):
		target_label.text = "EXPLORE — encontre algo para absorver"
		return
	var item_tier := int(nearest_absorbable.get_meta("tier", 1))
	var item_name := str(nearest_absorbable.get_meta("display_name", "OBJETO"))
	var required_level := _required_level_for_tier(item_tier)
	if nearest_distance > 8.0:
		target_label.text = "ALVO: %s — aproxime-se" % item_name
	elif player_level < required_level:
		target_label.text = "%s BLOQUEADO — requer nível %d" % [item_name, required_level]
	else:
		target_label.text = "ALVO: %s — toque em ABSORVER" % item_name

func _required_level_for_tier(tier: int) -> int:
	return [0, 1, 3, 5, 8, 12, 18, 25][clampi(tier, 0, 7)]

func _try_absorb_nearest() -> void:
	if not is_instance_valid(nearest_absorbable) or nearest_distance > 8.0:
		if is_instance_valid(target_label):
			target_label.text = "CHEGUE MAIS PERTO DE UM OBJETO"
		return
	var tier := int(nearest_absorbable.get_meta("tier", 1))
	var required := _required_level_for_tier(tier)
	if player_level < required:
		if is_instance_valid(target_label):
			target_label.text = "NÍVEL INSUFICIENTE — precisa do nível %d" % required
		return
	var gained := int(nearest_absorbable.get_meta("xp", 8))
	var name := str(nearest_absorbable.get_meta("display_name", "OBJETO"))
	absorb_nodes.erase(nearest_absorbable)
	nearest_absorbable.queue_free()
	player_xp += gained
	if is_instance_valid(player_ref):
		player_ref.call("play_absorb_feedback")
	while player_xp >= xp_to_next:
		player_xp -= xp_to_next
		player_level += 1
		xp_to_next = int(40 + pow(float(player_level), 1.15) * 5.0)
		if is_instance_valid(player_ref) and player_ref.has_method("set_growth_level"):
			player_ref.call("set_growth_level", player_level)
	if is_instance_valid(target_label):
		target_label.text = "%s ABSORVIDO  +%d XP" % [name, gained]
	_update_absorption_hud()


func _create_car() -> void:
	var car := Node3D.new()
	car.name = "CARRO_ABSORVIVEL"
	car.set_meta("tier", 5)
	car.set_meta("xp", 90)
	car.set_meta("display_name", "CARRO")
	car.set_meta("bob", 0.0)
	car.position = Vector3(6, 0, -7)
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
	absorb_nodes.append(car)

func _create_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player_ref = player
	player.position = Vector3(0, 0.2, 5)
	add_child(player)

func _create_mobile_controls() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	for action in ["morph", "sprint", "jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("morph", KEY_M)
	_add_key("sprint", KEY_SHIFT)
	_add_key("jump", KEY_SPACE)

	var layer := CanvasLayer.new()
	add_child(layer)

	# VesperaFX: pixel grid + Bayer dithering no mundo, sem afetar os botões da HUD.
	var retro_overlay := ColorRect.new()
	retro_overlay.name = "VesperaRetroPostFX"
	retro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	retro_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var retro_shader := load("res://addons/vespera_fx/main.gdshader") as Shader
	if retro_shader != null:
		var retro_material := ShaderMaterial.new()
		retro_material.shader = retro_shader
		retro_material.set_shader_parameter("u_pixelation_enabled", true)
		retro_material.set_shader_parameter("u_pixelation_size", 2)
		retro_material.set_shader_parameter("u_dither_mode", 1)
		retro_material.set_shader_parameter("u_dither_level", 12)
		retro_material.set_shader_parameter("u_palette_shading_enabled", false)
		retro_overlay.material = retro_material
	layer.add_child(retro_overlay)

	# Analógico FIXO no canto inferior esquerdo. O controle é processado aqui,
	# sem depender do addon, para evitar conflito de áreas e falhas de multitouch.
	joystick_base = Panel.new()
	joystick_base.name = "JoystickBase"
	joystick_base.size = Vector2(154, 154)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.025, 0.045, 0.065, 0.72)
	base_style.corner_radius_top_left = 77
	base_style.corner_radius_top_right = 77
	base_style.corner_radius_bottom_left = 77
	base_style.corner_radius_bottom_right = 77
	base_style.border_width_left = 3
	base_style.border_width_top = 3
	base_style.border_width_right = 3
	base_style.border_width_bottom = 3
	base_style.border_color = Color(0.18, 0.78, 0.95, 0.92)
	base_style.shadow_color = Color(0.0, 0.55, 0.85, 0.28)
	base_style.shadow_size = 10
	joystick_base.add_theme_stylebox_override("panel", base_style)
	layer.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.size = Vector2(62, 62)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.72, 0.94, 1.0, 0.96)
	knob_style.corner_radius_top_left = 31
	knob_style.corner_radius_top_right = 31
	knob_style.corner_radius_bottom_left = 31
	knob_style.corner_radius_bottom_right = 31
	knob_style.border_width_left = 2
	knob_style.border_width_top = 2
	knob_style.border_width_right = 2
	knob_style.border_width_bottom = 2
	knob_style.border_color = Color(0.12, 0.68, 0.9, 1.0)
	knob_style.shadow_color = Color(0.0, 0.45, 0.8, 0.35)
	knob_style.shadow_size = 8
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)
	joystick_radius = 47.0

	# Analógico direito independente para controlar a câmera.
	camera_joystick_base = Panel.new()
	camera_joystick_base.name = "CameraJoystickBase"
	camera_joystick_base.size = Vector2(154, 154)
	camera_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var camera_base_style := StyleBoxFlat.new()
	camera_base_style.bg_color = Color(0.025, 0.045, 0.065, 0.68)
	camera_base_style.set_corner_radius_all(77)
	camera_base_style.set_border_width_all(3)
	camera_base_style.border_color = Color(0.30, 0.82, 0.48, 0.90)
	camera_joystick_base.add_theme_stylebox_override("panel", camera_base_style)
	layer.add_child(camera_joystick_base)
	camera_joystick_knob = Panel.new()
	camera_joystick_knob.name = "CameraJoystickKnob"
	camera_joystick_knob.size = Vector2(62, 62)
	camera_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var camera_knob_style := StyleBoxFlat.new()
	camera_knob_style.bg_color = Color(0.78, 0.96, 0.82, 0.96)
	camera_knob_style.set_corner_radius_all(31)
	camera_knob_style.set_border_width_all(2)
	camera_knob_style.border_color = Color(0.20, 0.72, 0.38, 1.0)
	camera_joystick_knob.add_theme_stylebox_override("panel", camera_knob_style)
	camera_joystick_base.add_child(camera_joystick_knob)
	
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
	morph_button.text = "ABSORVER"
	morph_button.custom_minimum_size = Vector2(142, 60)
	morph_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	morph_button.position = Vector2(-158, -82)
	morph_button.add_theme_font_size_override("font_size", 13)
	_style_touch_button(morph_button, Color(0.10, 0.72, 0.92))
	morph_button.pressed.connect(_try_absorb_nearest)
	layer.add_child(morph_button)

	var skin_button := Button.new()
	skin_button.text = "TROCAR SKIN"
	skin_button.custom_minimum_size = Vector2(126, 42)
	skin_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skin_button.position = Vector2(-142, -192)
	skin_button.add_theme_font_size_override("font_size", 11)
	_style_touch_button(skin_button, Color(0.18, 0.58, 0.78))
	skin_button.pressed.connect(_on_skin_pressed)
	layer.add_child(skin_button)

	var form_button := Button.new()
	form_button.text = "CICLAR FORMA"
	form_button.custom_minimum_size = Vector2(126, 42)
	form_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	form_button.position = Vector2(-142, -244)
	form_button.add_theme_font_size_override("font_size", 11)
	_style_touch_button(form_button, Color(0.18, 0.58, 0.78))
	form_button.pressed.connect(_on_form_pressed)
	layer.add_child(form_button)

	var dissolve_button := Button.new()
	dissolve_button.text = "ESPALHAR BLOCOS"
	dissolve_button.custom_minimum_size = Vector2(142, 46)
	dissolve_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dissolve_button.position = Vector2(-158, -142)
	dissolve_button.add_theme_font_size_override("font_size", 11)
	_style_touch_button(dissolve_button, Color(0.15, 0.78, 0.72))
	dissolve_button.pressed.connect(_on_dissolve_pressed)
	layer.add_child(dissolve_button)

	var jump_button := Button.new()
	jump_button.text = "PULAR"
	jump_button.custom_minimum_size = Vector2(92, 52)
	jump_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_button.position = Vector2(-278, -82)
	_style_touch_button(jump_button, Color(0.20, 0.78, 0.95))
	jump_button.button_down.connect(_press_action.bind("jump"))
	jump_button.button_up.connect(_release_action.bind("jump"))
	layer.add_child(jump_button)

	var sprint_button := Button.new()
	sprint_button.text = "CORRER"
	sprint_button.custom_minimum_size = Vector2(92, 46)
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_button.position = Vector2(-278, -140)
	_style_touch_button(sprint_button, Color(0.95, 0.58, 0.16))
	sprint_button.button_down.connect(_press_action.bind("sprint"))
	sprint_button.button_up.connect(_release_action.bind("sprint"))
	layer.add_child(sprint_button)

	var title := Label.new()
	title.text = "FORMA: HUMANOIDE"
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = Vector2(18, 18)
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)
	if is_instance_valid(player_ref):
		player_ref.set("form_label", title)
		player_ref.call("_set_form_label")

	progression_label = Label.new()
	progression_label.text = "NÍVEL 1  |  XP 0 / 40"
	progression_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	progression_label.position = Vector2(-230, 18)
	progression_label.custom_minimum_size = Vector2(212, 28)
	progression_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progression_label.add_theme_font_size_override("font_size", 16)
	progression_label.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
	layer.add_child(progression_label)

	target_label = Label.new()
	target_label.text = "EXPLORE — encontre algo para absorver"
	target_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	target_label.position = Vector2(18, 48)
	target_label.custom_minimum_size = Vector2(340, 28)
	target_label.add_theme_font_size_override("font_size", 13)
	target_label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98))
	layer.add_child(target_label)


func _style_touch_button(button: Button, accent: Color) -> void:
	button.add_theme_color_override("font_color", Color(0.91, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_font_size_override("font_size", 12)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.055, 0.085, 0.90)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(14)
	normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.24)
	normal.shadow_size = 7
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.055, 0.13, 0.18, 0.96)
	hover.shadow_size = 11
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.55)
	pressed.shadow_size = 2
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _update_joystick_default_position() -> void:
	if not is_instance_valid(joystick_base):
		return
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	joystick_base.position = Vector2(22.0, maxf(18.0, screen_size.y - joystick_base.size.y - 26.0))
	if is_instance_valid(camera_joystick_base):
		camera_joystick_base.position = Vector2(maxf(18.0, screen_size.x - camera_joystick_base.size.x - 22.0), maxf(18.0, screen_size.y - camera_joystick_base.size.y - 26.0))
		if is_instance_valid(camera_joystick_knob):
			camera_joystick_knob.position = (camera_joystick_base.size - camera_joystick_knob.size) * 0.5
	joystick_default_position = joystick_base.position
	if is_instance_valid(joystick_knob):
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5

func _input(event: InputEvent) -> void:
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			# Esquerda inferior = movimento; direita superior = câmera.
			if event.position.x < screen_size.x * 0.52 and event.position.y > screen_size.y * 0.38 and joystick_finger == -1:
				joystick_finger = event.index
				_update_joystick(event.position)
			elif event.position.x > screen_size.x * 0.52 and event.position.y < screen_size.y * 0.70 and camera_finger == -1:
				camera_finger = event.index
				camera_last_position = event.position
				_update_camera_joystick(event.position)
		else:
			if event.index == joystick_finger:
				joystick_finger = -1
				_reset_joystick()
			elif event.index == camera_finger:
				camera_finger = -1
				_reset_camera_joystick()
	elif event is InputEventScreenDrag:
		if event.index == joystick_finger:
			_update_joystick(event.position)
		elif event.index == camera_finger:
			_rotate_camera(event.position - camera_last_position)
			camera_last_position = event.position
			_update_camera_joystick(event.position)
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
	if not is_instance_valid(joystick_base) or not is_instance_valid(joystick_knob):
		return
	var center: Vector2 = joystick_base.global_position + joystick_base.size * 0.5
	var offset: Vector2 = screen_position - center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + offset
	var strength: Vector2 = offset / joystick_radius
	var magnitude: float = strength.length()
	if magnitude < 0.10:
		strength = Vector2.ZERO
	else:
		var curved: float = pow(inverse_lerp(0.10, 1.0, minf(magnitude, 1.0)), 1.05)
		strength = strength.normalized() * curved
	_set_move_action("move_right", maxf(strength.x, 0.0))
	_set_move_action("move_left", maxf(-strength.x, 0.0))
	_set_move_action("move_back", maxf(strength.y, 0.0))
	_set_move_action("move_forward", maxf(-strength.y, 0.0))

func _set_move_action(action: String, strength: float) -> void:
	if strength > 0.04:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _reset_joystick() -> void:
	if is_instance_valid(joystick_knob) and is_instance_valid(joystick_base):
		joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5
	if is_instance_valid(joystick_base):
		joystick_base.position = joystick_default_position
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action)

func _update_camera_joystick(screen_position: Vector2) -> void:
	if not is_instance_valid(camera_joystick_base) or not is_instance_valid(camera_joystick_knob):
		return
	var center: Vector2 = camera_joystick_base.global_position + camera_joystick_base.size * 0.5
	var offset := screen_position - center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	camera_joystick_knob.position = (camera_joystick_base.size - camera_joystick_knob.size) * 0.5 + offset

func _reset_camera_joystick() -> void:
	if is_instance_valid(camera_joystick_knob) and is_instance_valid(camera_joystick_base):
		camera_joystick_knob.position = (camera_joystick_base.size - camera_joystick_knob.size) * 0.5

func _rotate_camera(delta_position: Vector2) -> void:
	if not is_instance_valid(player_ref):
		return
	player_ref.call("rotate_camera", delta_position)

func _on_dissolve_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("toggle_dissolve")

func _on_form_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("cycle_form")

func _on_skin_pressed() -> void:
	if is_instance_valid(player_ref):
		player_ref.call("cycle_skin")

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
