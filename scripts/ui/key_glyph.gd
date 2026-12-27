class_name KeyGlyph
extends Control

@export var label := ""
@export var round := false
@export var joystick := false
@export var radius := 16.0
@export var icon: Texture2D

const FILL := Color(0.26, 0.28, 0.4, 0.75)
const RIM := Color(0.6, 0.62, 0.8, 0.9)
const KEY_FILL := Color(0.109804, 0.109804, 0.187545)
const KEY_EDGE := Color(0.541176, 0.478431, 0.784314)
const KEY_LIP := Color(0.352941, 0.290196, 0.541176)
const TEXT := Color(0.94902, 0.756863, 0.305882)
const SHADOW := Color(0, 0, 0, 0.7)
const HEIGHT := 20.0
const PILL_PAD := 10.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(HEIGHT, HEIGHT)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	if round:
		if icon != null:
			var c := size * 0.5
			var r := minf(size.x, size.y) * 0.5
			draw_circle(c, r, RIM)
			draw_circle(c, r - 1.0, FILL)
			draw_texture_rect(icon, Rect2(c - Vector2(8, 8), Vector2(16, 16)), false)
			return
		if joystick:
			var center := size * 0.5
			draw_circle(center, HEIGHT * 0.5, RIM)
			draw_circle(center, HEIGHT * 0.5 - 1.0, FILL)
			draw_circle(center, HEIGHT * 0.17, TEXT)
			return
		var pill := StyleBoxFlat.new()
		pill.bg_color = FILL
		pill.set_corner_radius_all(int(HEIGHT * 0.5))
		pill.set_border_width_all(1)
		pill.border_color = RIM
		pill.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		_text(Vector2(size.x * 0.5, size.y * 0.5 + 4), label, Color(1, 0.92, 0.65))
		return
	var rect := Rect2(Vector2(1, 1), size - Vector2(2, 3))
	draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size), KEY_LIP)
	draw_rect(rect, KEY_FILL)
	draw_rect(rect, KEY_EDGE, false, 1.0)
	if label != "":
		_text(Vector2(size.x * 0.5, size.y * 0.5 + 4), label, TEXT)


func _text(center: Vector2, text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var pos := center - Vector2(width * 0.5, 0)
	draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SHADOW)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
