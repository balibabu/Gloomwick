extends Control

const LAMP_TEXTURE := preload("res://art/lamp.png")
const HOW_TO_SCENE := preload("res://scenes/ui/how_to_play.tscn")
const CONFIRM_SCENE := preload("res://scenes/ui/confirm_dialog.tscn")
const NEW_GAME_WARNING := "START A NEW GAME? YOUR SAVED PROGRESS WILL BE ERASED."
const GLOW_MIN := 0.28
const GLOW_MAX := 0.45
const GLOW_PERIOD := 1.3
const PROGRESS_TIME := 60.0

var _busy := false
var _how_to: Control
var _confirm: Control

@onready var _lamp: AnimatedSprite2D = $Lamp
@onready var _glow: Sprite2D = $Glow
@onready var _new_game: Button = $Buttons/NewGame
@onready var _continue: Button = $Buttons/Continue
@onready var _how_to_button: Button = $Buttons/HowTo
@onready var _quit: Button = $Buttons/Quit


func _ready() -> void:
	_lamp.sprite_frames = Frames.build(LAMP_TEXTURE, Vector2i(16, 32), {
		"lit": {"row": 0, "cols": [3, 4, 5], "fps": 6.0},
	})
	_lamp.play("lit")
	_refresh_continue()
	_new_game.pressed.connect(_on_new_game)
	_continue.pressed.connect(_on_continue)
	_how_to_button.pressed.connect(_on_how_to)
	_quit.pressed.connect(_on_quit)
	_how_to = HOW_TO_SCENE.instantiate()
	add_child(_how_to)
	resized.connect(_center_decor)
	_center_decor()
	_how_to.closed.connect(_how_to_button.grab_focus)
	_confirm = CONFIRM_SCENE.instantiate()
	add_child(_confirm)
	_confirm.confirmed.connect(_start_new_game)
	_confirm.cancelled.connect(_new_game.grab_focus)
	var tween := create_tween().set_loops()
	tween.tween_property(_glow, "modulate:a", GLOW_MAX, GLOW_PERIOD).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_glow, "modulate:a", GLOW_MIN, GLOW_PERIOD).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _refresh_continue() -> void:
	_continue.visible = has_progress()
	if _continue.visible:
		_continue.grab_focus()
	else:
		_new_game.grab_focus()


func has_progress() -> bool:
	if not SaveData.has_save():
		return false
	var data: Dictionary = SaveData.load_game()
	if data.is_empty():
		return false
	if int(data.get("district", 0)) > 0 or int(data.get("embers", 0)) > 0 or int(data.get("deaths", 0)) > 0:
		return true
	if float(data.get("play_time", 0.0)) >= PROGRESS_TIME:
		return true
	if not data.get("open_gates", []).is_empty():
		return true
	for field in ["lit_lamps", "respawn_lamp", "bridges"]:
		var entry: Variant = data.get(field, {})
		if entry is Dictionary and not entry.is_empty():
			return true
	for tier in data.get("upgrades", {}).values():
		if int(tier) > 0:
			return true
	return false


func _center_decor() -> void:
	var center := Vector2(size.x / 2.0, 84.0)
	_lamp.position = center
	_glow.position = center


func _on_new_game() -> void:
	if _busy:
		return
	Game.play_sfx("menu_select")
	if has_progress():
		_confirm.open(NEW_GAME_WARNING)
		return
	_start_new_game()


func _start_new_game() -> void:
	if _busy:
		return
	_busy = true
	Game.new_game()


func _on_continue() -> void:
	if _busy:
		return
	Game.play_sfx("menu_select")
	if not Game.continue_game():
		_refresh_continue()
		return
	_busy = true


func _on_quit() -> void:
	get_tree().quit()


func _on_how_to() -> void:
	Game.play_sfx("menu_select")
	_how_to.open()
