extends Area3D
class_name AbsorbableMatter

@export var mass_value: float = 0.2
@export_enum("orb", "cube", "capsule", "crystal") var form_id: String = "orb"
@export var body_color: Color = Color(0.35, 0.65, 1.0)

var mesh_instance: MeshInstance3D
var consumed: bool = false

func _ready() -> void:
	add_to_group("absorbables")
	monitoring = true
	collision_layer = 0
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = minf(maxf(0.18, pow(mass_value, 0.25) * 0.52), 12.0)
	collision.shape = sphere_shape
	add_child(collision)

	mesh_instance = MeshInstance3D.new()
	match form_id:
		"cube":
			mesh_instance.mesh = BoxMesh.new()
		"capsule":
			mesh_instance.mesh = CapsuleMesh.new()
		"crystal":
			mesh_instance.mesh = PrismMesh.new()
		_:
			mesh_instance.mesh = SphereMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = body_color
	material.roughness = 0.32
	material.metallic = 0.12
	material.emission_enabled = true
	material.emission = body_color * 0.12
	mesh_instance.material_override = material
	var object_scale: float = maxf(0.28, pow(mass_value, 0.25))
	mesh_instance.scale = Vector3.ONE * object_scale
	add_child(mesh_instance)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if consumed:
		return
	if body.has_method("try_absorb"):
		body.try_absorb(self)

func consume() -> void:
	if consumed:
		return
	consumed = true
	queue_free()
