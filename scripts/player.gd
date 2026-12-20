extends CharacterBody3D
class_name ColonyPlayer

signal mass_changed(new_mass: float, new_form: String)

@export var move_speed: float = 8.0
@export var acceleration: float = 24.0
@export var initial_mass: float = 1.0

var mass: float = 1.0
var current_form: String = "colony"
var current_color: Color = Color(0.12, 0.88, 0.72)
var move_input: Vector2 = Vector2.ZERO
var touch_origin: Vector2 = Vector2.ZERO
var touch_active: bool = false
var touch_pointer: int = -1
var visual: MeshInstance3D
var body_shape: CollisionShape3D
var body_material: StandardMaterial3D

func _ready() -> void:
	mass = initial_mass
	_build_body()
	mass_changed.emit(mass, current_form)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x <= get_viewport().get_visible_rect().size.x * 0.55:
			touch_active = true
			touch_pointer = event.index
			touch_origin = event.position
			move_input = Vector2.ZERO
		elif not event.pressed and event.index == touch_pointer:
			touch_active = false
			touch_pointer = -1
			move_input = Vector2.ZERO
	elif event is InputEventScreenDrag and touch_active and event.index == touch_pointer:
		var delta: Vector2 = event.position - touch_origin
		move_input = (delta / 90.0).limit_length(1.0)

func _physics_process(delta: float) -> void:
	var keyboard_input: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction: Vector2 = move_input if touch_active else keyboard_input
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
	visual.name = "LivingColony"
	visual.mesh = SphereMesh.new()
	body_material = StandardMaterial3D.new()
	body_material.albedo_color = current_color
	body_material.metallic = 0.18
	body_material.roughness = 0.24
	body_material.emission_enabled = true
	body_material.emission = current_color * 0.22
	visual.material_override = body_material
	add_child(visual)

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
		target.consume()
	mass_changed.emit(mass, current_form)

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
	body_material.albedo_color = current_color
	body_material.emission = current_color * 0.22
	var visual_scale: float = clampf(pow(mass, 0.22), 0.85, 7.0)
	visual.scale = Vector3.ONE * visual_scale
	var sphere_shape := body_shape.shape as SphereShape3D
	sphere_shape.radius = 0.62 * visual_scale
