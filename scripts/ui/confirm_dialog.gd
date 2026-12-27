extends Control

signal confirmed
signal cancelled

@onready var _message: Label = $Panel/Items/Message
@onready var _yes: Button = $Panel/Items/Buttons/Yes
@onready var _no: Button = $Panel/Items/Buttons/No


func _ready() -> void:
	visible = false
	_yes.pressed.connect(_on_yes)
	_no.pressed.connect(_on_no)


func open(message: String, yes_label := "YES", no_label := "CANCEL") -> void:
	_message.text = message
	_yes.text = yes_label
	_no.text = no_label
	visible = true
	_no.grab_focus()


func _on_yes() -> void:
	Game.play_sfx("menu_select")
	visible = false
	confirmed.emit()


func _on_no() -> void:
	Game.play_sfx("menu_move")
	visible = false
	cancelled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	var back := key != null and key.pressed and not key.echo and (key.keycode == KEY_BACK or key.keycode == KEY_ESCAPE)
	if back:
		get_viewport().set_input_as_handled()
		_on_no()
