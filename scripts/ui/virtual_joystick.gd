extends Control

const RADIUS := 24.0
const DEAD_ZONE := 0.15
const KNOB_RADIUS := 10.0
const HINT := Vector2(40, 140)
const HINT_RADIUS := 14.0
const RING_COLOR := Color(1, 1, 1, 0.25)
const BASE_COLOR := Color(1, 1, 1, 0.08)
const KNOB_COLOR := Color(1, 0.9, 0.6, 0.8)
const KNOB_RIM_COLOR := Color(1, 1, 1, 0.5)
const ACTIONS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]

var _touch_index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _process(_delta: float) -> void:
	if _touch_index == -1:
		return
	var dir := (_knob - _origin) / RADIUS
	if dir.length() < DEAD_ZONE:
		dir = Vector2.ZERO
	_apply("move_right", dir.x)
	_apply("move_left", -dir.x)
	_apply("move_down", dir.y)
	_apply("move_up", -dir.y)


func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			if _touch_index == -1:
				_touch_index = touch.index
				_origin = touch.position
				_knob = touch.position
				queue_redraw()
				accept_event()
		elif touch.index == _touch_index:
			release()
			accept_event()
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _touch_index:
		_knob = _origin + (drag.position - _origin).limit_length(RADIUS)
		queue_redraw()


func release() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	for action in ACTIONS:
		Input.action_release(action)
	queue_redraw()


func is_active() -> bool:
	return _touch_index != -1


func _apply(action: String, amount: float) -> void:
	if amount > 0.0:
		Input.action_press(action, minf(amount, 1.0))
	else:
		Input.action_release(action)


func _draw() -> void:
	if _touch_index == -1:
		draw_arc(HINT, HINT_RADIUS, 0.0, TAU, 28, RING_COLOR, 1.0)
		draw_circle(HINT, 3.0, RING_COLOR)
		return
	draw_circle(_origin, RADIUS, BASE_COLOR)
	draw_arc(_origin, RADIUS, 0.0, TAU, 40, RING_COLOR, 1.0)
	draw_circle(_knob, KNOB_RADIUS, KNOB_COLOR)
	draw_arc(_knob, KNOB_RADIUS, 0.0, TAU, 20, KNOB_RIM_COLOR, 1.0)
