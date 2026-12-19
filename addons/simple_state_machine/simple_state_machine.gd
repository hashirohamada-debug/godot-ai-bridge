@tool
class_name SimpleStateMachine
extends Node

## Lightweight state machine for enemy/NPC logic.
## Register states with enter/update/exit Callables, then change_state().

signal state_changed(previous_state: StringName, new_state: StringName)

@export var controlled_node_path: NodePath

var controlled_node: Node
var current_state: StringName = &""
var _states: Dictionary = {}

func _ready() -> void:
	if not controlled_node_path.is_empty():
		controlled_node = get_node_or_null(controlled_node_path)
	if controlled_node == null:
		controlled_node = get_parent()

func register_state(
	state_name: StringName,
	on_enter: Callable = Callable(),
	on_update: Callable = Callable(),
	on_exit: Callable = Callable()
) -> void:
	_states[state_name] = {
		"enter": on_enter,
		"update": on_update,
		"exit": on_exit
	}

func change_state(next_state: StringName) -> bool:
	if not _states.has(next_state) or next_state == current_state:
		return false
	var previous: StringName = current_state
	if _states.has(current_state):
		var exit_callback: Callable = _states[current_state].get("exit", Callable())
		if exit_callback.is_valid():
			exit_callback.call(controlled_node)
	current_state = next_state
	var enter_callback: Callable = _states[current_state].get("enter", Callable())
	if enter_callback.is_valid():
		enter_callback.call(controlled_node)
	state_changed.emit(previous, current_state)
	return true

func _physics_process(delta: float) -> void:
	if not _states.has(current_state):
		return
	var update_callback: Callable = _states[current_state].get("update", Callable())
	if update_callback.is_valid():
		update_callback.call(controlled_node, delta)

func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)

func get_state_names() -> Array[StringName]:
	var result: Array[StringName] = []
	for state_name in _states.keys():
		result.append(StringName(state_name))
	return result
