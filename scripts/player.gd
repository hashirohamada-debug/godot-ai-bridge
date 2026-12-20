extends CharacterBody3D
class_name ColonyPlayer

signal mass_changed(new_mass: float, new_form: String)
signal matter_absorbed(new_mass: float, new_form: String)

@export var move_speed: float = 8.0
@export var acceleration: float = 24.0
@export var initial_mass: float = 1.0

var mass: float = 1.0
var current_form: String = "colony"
var current_color: Color = Color(0.12, 0.88, 0.72)
var move_input: Vector2 = Vector2.ZERO
var joystick_active: bool = false
var visual: MeshInstance3D
var body_shape: CollisionShape3D
var body_material: StandardMaterial3D
var molecule_material: StandardMaterial3D
var molecule_multimesh: MultiMesh
var molecule_directions: Array[Vector3] = []
var molecule_phases: Array[float] = []

func _ready() -> void:
	mass = initial_mass
	_build_body()
	mass_changed.emit(mass, current_form)

func _process(_delta: float) -> void:
	if molecule_multimesh == null:
		return
	var time_seconds: float = float(Time.get_ticks_msec()) / 1000.0
	for index in range(molecule_directions.size()):
		var phase: float = molecule_phases[index]
		var pulse: float = 0.91 + sin(time_seconds * 2.3 + phase) * 0.055
		var cell_scale: float = 0.88 + sin(time_seconds * 3.1 + phase * 1.7) * 0.10
		var cell_position: Vector3 = molecule_directions[index] * pulse
		var cell_transform := Transform3D(Basis().scaled(Vector3.ONE * cell_scale), cell_position)
		molecule_multimesh.set_instance_transform(index, cell_transform)

func set_move_input(direction: Vector2) -> void:
	move_input = direction.limit_length(1.0)
	joystick_active = true

func clear_move_input() -> void:
	move_input = Vector2.ZERO
	joystick_active = false

func _physics_process(delta: float) -> void:
	var keyboard_input: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction: Vector2 = move_input if joystick_active else keyboard_input
	var desired_velocity := Vector3(direction.x, 0.0, direction.y) * move_speed
	velocity.x = move_toward(velocity.x, desired_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired_velocity.z, acceleration * delta)
	velocity.y = 0.0
	move_and_slide()

func _build_body() -> void:
	body_shape = CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.62
	body_shape.shape = sphere_shape
	add_child(body_shape)

	visual = MeshInstance3D.new()
	visual.name = "LivingColonyCore"
	visual.mesh = SphereMesh.new()
	body_material = StandardMaterial3D.new()
	body_material.albedo_color = current_color.darkened(0.18)
	body_material.metallic = 0.22
	body_material.roughness = 0.2
	body_material.emission_enabled = true
	body_material.emission = current_color * 0.16
	visual.material_override = body_material
	add_child(visual)
	_build_molecule_shell()

func _build_molecule_shell() -> void:
	var molecule_visual := MultiMeshInstance3D.new()
	molecule_visual.name = "LivingMolecules"
	molecule_multimesh = MultiMesh.new()
	molecule_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var cell_mesh := SphereMesh.new()
	cell_mesh.radius = 0.29
	cell_mesh.height = 0.58
	molecule_multimesh.mesh = cell_mesh
	var cell_count: int = 36
	molecule_multimesh.instance_count = cell_count
	molecule_visual.multimesh = molecule_multimesh

	molecule_material = StandardMaterial3D.new()
	molecule_material.albedo_color = current_color.lightened(0.14)
	molecule_material.metallic = 0.12
	molecule_material.roughness = 0.18
	molecule_material.emission_enabled = true
	molecule_material.emission = current_color * 0.42
	molecule_visual.material_override = molecule_material
	visual.add_child(molecule_visual)

	for index in range(cell_count):
		var fraction: float = float(index) / float(cell_count - 1)
		var y: float = 1.0 - fraction * 2.0
		var ring_radius: float = sqrt(maxf(0.0, 1.0 - y * y))
		var angle: float = 2.399963229728653 * float(index)
		var direction := Vector3(cos(angle) * ring_radius, y, sin(angle) * ring_radius)
		molecule_directions.append(direction * 0.91)
		molecule_phases.append(float(index) * 0.73)

func try_absorb(target: Node) -> void:
	if not is_instance_valid(target) or not target.is_in_group("absorbables"):
		return
	var target_mass: float = float(target.get("mass_value"))
	var absorption_limit: float = maxf(0.12, mass * 0.42)
	if target_mass > absorption_limit:
		return

	var gained_mass: float = target_mass * 0.82
	mass += gained_mass
	var target_form: String = str(target.get("form_id"))
	var target_color: Color = target.get("body_color")
	_morph_into(target_form, target_color)
	if target.has_method("consume"):
		target.call("consume")
	mass_changed.emit(mass, current_form)
	matter_absorbed.emit(mass, current_form)

func _morph_into(form_id: String, new_color: Color) -> void:
	current_form = form_id
	current_color = new_color
	var new_mesh: PrimitiveMesh
	match form_id:
		"cube":
			new_mesh = BoxMesh.new()
		"capsule":
			new_mesh = CapsuleMesh.new()
		"crystal":
			new_mesh = PrismMesh.new()
		"orb":
			new_mesh = SphereMesh.new()
		_:
			new_mesh = SphereMesh.new()
	visual.mesh = new_mesh
	body_material.albedo_color = current_color.darkened(0.18)
	body_material.emission = current_color * 0.16
	molecule_material.albedo_color = current_color.lightened(0.14)
	molecule_material.emission = current_color * 0.42
	var visual_scale: float = maxf(0.85, pow(mass, 0.22))
	visual.scale = Vector3.ONE * visual_scale
	var sphere_shape := body_shape.shape as SphereShape3D
	sphere_shape.radius = minf(0.62 * visual_scale, 12.0)
