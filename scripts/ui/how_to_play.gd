extends Control

signal closed

const ICONS := preload("res://art/icons.png")
const LAMP := preload("res://art/lamp.png")
const ENEMIES := preload("res://art/enemies.png")
const HEARTS := preload("res://art/hearts.png")
const BUTTON_ICONS := preload("res://art/button_icons.png")
const GOLD := Color(0.94902, 0.756863, 0.305882)
const MUTED := Color(0.66, 0.66, 0.76)

var _touch := false

@onready var _controls: VBoxContainer = $Panel/Items/Columns/Controls
@onready var _rules: VBoxContainer = $Panel/Items/Columns/Rules
@onready var _got_it: Button = $Panel/Items/GotIt


func _ready() -> void:
	visible = false
	_got_it.pressed.connect(_on_got_it)
	_build()


func open() -> void:
	visible = true
	_got_it.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _on_got_it() -> void:
	Game.play_sfx("menu_select")
	close()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	var back := key != null and key.pressed and not key.echo and (key.keycode == KEY_BACK or key.keycode == KEY_ESCAPE)
	if back or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	_touch = Game.touch_controls_visible()
	_control_row("WASD", -1, "MOVE", "")
	_control_row("J", 0, "SWING", "KILLS FOES")
	_control_row("K", 1, "FLARE", "STUNS FOES")
	_control_row("SPACE", 2, "DASH", "NO DAMAGE")
	_control_row("E", 3, "USE", "LIGHT LAMPS")
	_icon_row(ICONS, Vector2i(16, 16), 1, 16.0, "OIL IS LIGHT", "REFILL AT LAMPS")
	_icon_row(LAMP, Vector2i(16, 32), 4, 24.0, "LIGHT THEM ALL", "TO OPEN GATES")
	_icon_row(HEARTS, Vector2i(16, 16), 0, 16.0, "USE AT LAMPS", "REST + UPGRADES")
	_icon_row(ICONS, Vector2i(16, 16), 0, 16.0, "EMBERS", "BUY UPGRADES")
	_icon_row(ENEMIES, Vector2i(32, 32), 0, 24.0, "TOUCHING HURTS", "SWING OR RUN")


func _control_row(key: String, icon_col: int, line1: String, line2: String) -> void:
	var glyph := KeyGlyph.new()
	if _touch:
		glyph.round = true
		glyph.custom_minimum_size = Vector2(20, 20)
		if icon_col >= 0:
			glyph.icon = Frames.region(BUTTON_ICONS, Vector2i(16, 16), 0, icon_col)
		else:
			glyph.joystick = true
	else:
		glyph.label = key
		var font: Font = ThemeDB.fallback_font
		var width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		glyph.custom_minimum_size.x = maxf(KeyGlyph.HEIGHT, width + KeyGlyph.PILL_PAD)
	_append_row(_controls, glyph, line1, line2)


func _icon_row(texture: Texture2D, cell: Vector2i, col: int, height: float, line1: String, line2: String) -> void:
	var icon := TextureRect.new()
	icon.texture = Frames.region(texture, cell, 0, col)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, height)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_append_row(_rules, icon, line1, line2)


func _append_row(box: VBoxContainer, glyph: Control, line1: String, line2: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 5)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	text.add_child(_label(line1, GOLD))
	if line2 != "":
		text.add_child(_label(line2, MUTED))
	row.add_child(glyph)
	row.add_child(text)
	box.add_child(row)


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label
