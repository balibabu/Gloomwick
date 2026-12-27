class_name TouchActionButton
extends TouchScreenButton

@export var texture_disabled: Texture2D
@export var disabled := false:
	set(value):
		disabled = value
		_refresh()

var _normal: Texture2D
var _pressed_texture: Texture2D
var _action := ""


func _ready() -> void:
	_normal = texture_normal
	_pressed_texture = texture_pressed
	_action = action
	_refresh()


func _refresh() -> void:
	if _normal == null:
		return
	if disabled:
		action = ""
		texture_normal = texture_disabled if texture_disabled != null else _normal
		texture_pressed = texture_normal
	else:
		action = _action
		texture_normal = _normal
		texture_pressed = _pressed_texture
