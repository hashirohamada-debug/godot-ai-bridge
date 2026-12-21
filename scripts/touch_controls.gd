extends Control

signal hands_changed(left: Vector2, right: Vector2)
signal look_changed(delta: Vector2)
signal jump_pressed

var left_value := Vector2.ZERO
var right_value := Vector2.ZERO
var touch_slots: Dictionary = {}
var touch_origins: Dictionary = {}
var touch_positions: Dictionary = {}
var jump_rect := Rect2()
var pad_radius := 76.0
var active_look_index := -1
var last_look_position := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	var screen := size
	var left_center := Vector2(112.0, screen.y - 122.0)
	var right_center := Vector2(screen.x - 112.0, screen.y - 122.0)
	jump_rect = Rect2(Vector2(screen.x - 112.0, screen.y - 292.0), Vector2(92.0, 72.0))
	_draw_pad(left_center, left_value)
	_draw_pad(right_center, right_value)
	draw_circle(jump_rect.get_center(), 43.0, Color(0.9, 0.9, 0.9, 0.12))
	draw_arc(jump_rect.get_center(), 43.0, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	draw_string(ThemeDB.fallback_font, jump_rect.get_center() + Vector2(-21, 7), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)

func _draw_pad(center: Vector2, value: Vector2) -> void:
	draw_circle(center, pad_radius, Color(0.02, 0.03, 0.04, 0.28))
	draw_arc(center, pad_radius, 0.0, TAU, 56, Color(1, 1, 1, 0.42), 3.0)
	draw_circle(center + value * 43.0, 30.0, Color(0.92, 0.92, 0.92, 0.48))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var point := event.position
			if jump_rect.has_point(point):
				jump_pressed.emit()
				get_viewport().set_input_as_handled()
			elif point.y > size.y * 0.53:
				var side := "left" if point.x < size.x * 0.5 else "right"
				touch_slots[event.index] = side
				touch_origins[event.index] = point
				touch_positions[event.index] = point
				_update_touch(event.index, point)
				get_viewport().set_input_as_handled()
			else:
				active_look_index = event.index
				last_look_position = point
		else:
			if touch_slots.has(event.index):
				touch_slots.erase(event.index)
				touch_origins.erase(event.index)
				touch_positions.erase(event.index)
				_recalculate_hands()
			if active_look_index == event.index:
				active_look_index = -1
	elif event is InputEventScreenDrag:
		if touch_slots.has(event.index):
			_update_touch(event.index, event.position)
			get_viewport().set_input_as_handled()
		elif active_look_index == event.index:
			var delta := event.position - last_look_position
			last_look_position = event.position
			look_changed.emit(delta)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if jump_rect.has_point(event.position):
			jump_pressed.emit()

func _update_touch(index: int, point: Vector2) -> void:
	var origin: Vector2 = touch_origins.get(index, point)
	touch_positions[index] = point
	var value := ((point - origin) / pad_radius).limit_length(1.0)
	var side: String = touch_slots.get(index, "")
	if side == "left":
		left_value = value
	else:
		right_value = value
	hands_changed.emit(left_value, right_value)
	queue_redraw()

func _recalculate_hands() -> void:
	left_value = Vector2.ZERO
	right_value = Vector2.ZERO
	for index in touch_slots.keys():
		var point: Vector2 = touch_positions.get(index, touch_origins.get(index, Vector2.ZERO))
		_update_touch(index, point)
	hands_changed.emit(left_value, right_value)
	queue_redraw()
