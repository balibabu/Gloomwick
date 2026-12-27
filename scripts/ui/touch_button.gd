extends Control

@export var action: String = "attack"
@export var label: String = ""
@export var icon: Texture2D
@export var radius: float = 16.0
@export var base_color: Color = Color(0.26, 0.28, 0.4, 0.75)
@export var rim_color: Color = Color(0.6, 0.62, 0.8, 0.9)
@export var draw_bars: bool = false

const LOW_OIL_TINT := Color(0.32, 0.32, 0.34)
const LABEL_COLOR := Color(1, 0.92, 0.65, 1)
const LABEL_LOW_COLOR := Color(0.75, 0.75, 0.75, 1)
const SHADOW_COLOR := Color(0, 0, 0, 0.7)
const COOLDOWN_COLOR := Color(0, 0, 0, 0.6)
const COOLDOWN_STEPS := 24

var _touch_index := -1
var _pressed := false
var _cooldown := 1.0
var _low_oil := false


func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		if _touch_index == -1 and touch.position.distance_to(size / 2.0) <= radius:
			_touch_index = touch.index
			_set_pressed(true)
			accept_event()
	elif touch.index == _touch_index:
		release()
		accept_event()


func release() -> void:
	_touch_index = -1
	_set_pressed(false)


func set_cooldown(ratio: float) -> void:
	var value := clampf(ratio, 0.0, 1.0)
	if is_equal_approx(value, _cooldown):
		return
	_cooldown = value
	queue_redraw()


func set_low_oil(low: bool) -> void:
	if low == _low_oil:
		return
	_low_oil = low
	queue_redraw()


func _set_pressed(value: bool) -> void:
	if value == _pressed:
		return
	_pressed = value
	if _pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var base := base_color
	var rim := rim_color
	var text_color := LABEL_COLOR
	if _low_oil:
		base = base.lerp(Color(LOW_OIL_TINT.r, LOW_OIL_TINT.g, LOW_OIL_TINT.b, base.a), 0.65)
		rim = rim.lerp(Color(LOW_OIL_TINT.r, LOW_OIL_TINT.g, LOW_OIL_TINT.b, rim.a), 0.65)
		text_color = LABEL_LOW_COLOR
	if _pressed:
		base = base.lightened(0.3)
		rim = rim.lightened(0.35)
		text_color = Color.WHITE
	draw_circle(center, radius, rim)
	draw_circle(center, radius - 1.0, base)
	if _cooldown < 0.995:
		_draw_cooldown(center)
	if draw_bars:
		_draw_bars(center, text_color)
	elif icon != null:
		var tint := Color(1, 1, 0.75) if _pressed else Color.WHITE
		if _low_oil:
			tint = Color(0.7, 0.7, 0.7)
		draw_texture_rect(icon, Rect2(center - Vector2(8, 8), Vector2(16, 16)), false, tint)
	elif label != "":
		_draw_label(center, text_color)


func _draw_cooldown(center: Vector2) -> void:
	var points := PackedVector2Array([center])
	var sweep := TAU * (1.0 - _cooldown)
	for i in COOLDOWN_STEPS + 1:
		var angle := -PI / 2.0 + sweep * i / float(COOLDOWN_STEPS)
		points.append(center + Vector2.from_angle(angle) * (radius - 1.0))
	draw_colored_polygon(points, COOLDOWN_COLOR)


func _draw_bars(center: Vector2, color: Color) -> void:
	draw_rect(Rect2(center + Vector2(-3, -3), Vector2(2, 6)), color)
	draw_rect(Rect2(center + Vector2(1, -3), Vector2(2, 6)), color)


func _draw_label(center: Vector2, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var pos := Vector2(0.0, center.y + 4.0)
	draw_string(font, pos + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, SHADOW_COLOR)
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, color)
