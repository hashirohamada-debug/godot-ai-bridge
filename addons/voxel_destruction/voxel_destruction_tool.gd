@tool
class_name VoxelDestructionTool
extends RefCounted

## Runtime voxel breakup for mobile-friendly Godot 4 projects.
## Creates a bounded number of physics-driven cube fragments from a MeshInstance3D.

static func fracture(
	target: MeshInstance3D,
	parent: Node,
	voxel_size: float = 0.24,
	impulse_strength: float = 3.5,
	max_pieces: int = 180,
	lifetime: float = 7.0
) -> Array[RigidBody3D]:
	var fragments: Array[RigidBody3D] = []
	if not is_instance_valid(target) or target.mesh == null or not is_instance_valid(parent):
		return fragments

	var bounds: AABB = target.mesh.get_aabb()
	var dimensions: Vector3 = bounds.size.abs()
	if dimensions.length() < 0.001:
		return fragments

	var safe_limit: int = maxi(1, max_pieces)
	var estimated_volume: float = maxf(0.001, dimensions.x * dimensions.y * dimensions.z)
	var adaptive_size: float = maxf(voxel_size, pow(estimated_volume / float(safe_limit), 1.0 / 3.0))
	var step: float = maxf(0.08, adaptive_size)
	var counts := Vector3i(
		maxi(1, int(ceil(dimensions.x / step))),
		maxi(1, int(ceil(dimensions.y / step))),
		maxi(1, int(ceil(dimensions.z / step)))
	)
	var total: int = counts.x * counts.y * counts.z
	if total > safe_limit:
		step *= pow(float(total) / float(safe_limit), 1.0 / 3.0)
		counts = Vector3i(
			maxi(1, int(ceil(dimensions.x / step))),
			maxi(1, int(ceil(dimensions.y / step))),
			maxi(1, int(ceil(dimensions.z / step)))
		)

	var source_transform: Transform3D = target.global_transform
	var source_material: Material = target.material_override
	var center: Vector3 = bounds.position + bounds.size * 0.5
	var half_step: float = step * 0.5

	for x in range(counts.x):
		for y in range(counts.y):
			for z in range(counts.z):
				if fragments.size() >= safe_limit:
					break
				var local_position := bounds.position + Vector3(
					(float(x) + 0.5) * dimensions.x / float(counts.x),
					(float(y) + 0.5) * dimensions.y / float(counts.y),
					(float(z) + 0.5) * dimensions.z / float(counts.z)
				)
				var cell_size := Vector3(
					dimensions.x / float(counts.x),
					dimensions.y / float(counts.y),
					dimensions.z / float(counts.z)
				) * 0.92
				var fragment := RigidBody3D.new()
				fragment.name = "VoxelFragment_%03d" % fragments.size()
				fragment.mass = 0.08
				fragment.contact_monitor = false
				var visual := MeshInstance3D.new()
				var cube := BoxMesh.new()
				cube.size = cell_size
				visual.mesh = cube
				visual.material_override = source_material
				fragment.add_child(visual)
				var collision := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = cell_size
				collision.shape = box
				fragment.add_child(collision)
				parent.add_child(fragment)
				fragment.global_transform = source_transform * Transform3D(Basis(), local_position)
				var direction: Vector3 = (local_position - center).normalized()
				if direction.length_squared() < 0.01:
					direction = Vector3.UP
				direction += Vector3.UP * 0.45
				fragment.apply_central_impulse(source_transform.basis * direction.normalized() * impulse_strength)
				if lifetime > 0.0:
					var timer := Timer.new()
					timer.one_shot = true
					timer.wait_time = lifetime
					fragment.add_child(timer)
					timer.timeout.connect(fragment.queue_free)
					timer.start()
				fragments.append(fragment)

	target.queue_free()
	return fragments
