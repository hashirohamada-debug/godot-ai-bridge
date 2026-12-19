# VOXEL SHIFT — gameplay tools

These add-ons are pure GDScript and do not require native binaries, Rust, C++, or Android ABI builds.

## Voxel destruction

`voxel_destruction/voxel_destruction_tool.gd` exposes `VoxelDestructionTool.fracture()`.
It replaces a MeshInstance3D with a bounded number of physics-driven cube fragments.
The default cap is 180 fragments and fragments clean themselves up after 7 seconds.
Use a lower cap on weaker phones.

Example:

```gdscript
const DESTRUCTION := preload("res://addons/voxel_destruction/voxel_destruction_tool.gd")

func break_prop(prop: MeshInstance3D) -> void:
	DESTRUCTION.fracture(prop, get_tree().current_scene, 0.24, 3.5, 120, 5.0)
```

## Simple state machine

`simple_state_machine/simple_state_machine.gd` provides a small state machine for NPCs.
Register enter/update/exit callbacks and switch states with `change_state()`.

Example:

```gdscript
@onready var brain: SimpleStateMachine = $SimpleStateMachine

func _ready() -> void:
	brain.register_state(&"idle", _idle_enter, _idle_update)
	brain.register_state(&"chase", _chase_enter, _chase_update, _chase_exit)
	brain.change_state(&"idle")
```

These are deliberately lightweight building blocks, not a full replacement for the native Voxel Destruction or LimboAI extensions.
