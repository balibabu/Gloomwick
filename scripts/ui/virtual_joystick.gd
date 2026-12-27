extends Control

const BASE := preload("res://art/controls/joystick_base.png")
const KNOB := preload("res://art/controls/joystick_knob.png")
const ACTIONS: Array[String] = ["move_right", "move_left", "move_down", "move_up"]
const MAX_TRAVEL := 14.0
const DEAD_ZONE := 4.0

var _touch_index := -1
var _knob := Vector2.ZERO


func _process(_delta: float) -> void:
	if _touch_index == -1:
		return
	var strength := 0.0
	if _knob.length() > DEAD_ZONE:
		strength = (_knob.length() - DEAD_ZONE) / (MAX_TRAVEL - DEAD_ZONE)
	var dir := _knob.normalized() * minf(strength, 1.0) if strength > 0.0 else Vector2.ZERO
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
				_knob = Vector2.ZERO
				accept_event()
		elif touch.index == _touch_index:
			release()
			accept_event()
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _touch_index:
		_knob = (drag.position - size / 2.0).limit_length(MAX_TRAVEL)
		queue_redraw()


func release() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	_knob = Vector2.ZERO
	for action in ACTIONS:
		Input.action_release(action)
	queue_redraw()


func is_active() -> bool:
	return _touch_index != -1


func knob_offset() -> Vector2:
	return _knob


func _apply(action: String, amount: float) -> void:
	if amount > 0.0:
		Input.action_press(action, minf(amount, 1.0))
	else:
		Input.action_release(action)


func _draw() -> void:
	var center := size / 2.0
	draw_texture(BASE, center - BASE.get_size() / 2.0)
	draw_texture(KNOB, center + _knob - KNOB.get_size() / 2.0)
