class_name Lamp
extends Node2D

signal changed(lamp: Lamp)

const LIGHT_TEXTURE_RADIUS := 128.0
const WARNING_STREAM := preload("res://audio/snuff_warning.wav")

@export var light_time := 1.5
@export var circle_radius := 64.0
@export var is_brazier := false

var id := 0
var lit := false
var progress := 0.0
var flickering := false
var _time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var glow: PointLight2D = $Light
@onready var warning: AudioStreamPlayer = $Warning


func _ready() -> void:
	if is_brazier:
		sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
			"unlit": {"row": 3, "cols": [0], "fps": 1.0, "loop": false},
			"lit": {"row": 3, "cols": [1, 2, 3], "fps": 6.0},
		})
		sprite.offset = Vector2.ZERO
	else:
		sprite.sprite_frames = Frames.build(preload("res://art/lamp.png"), Vector2i(16, 32), {
			"unlit": {"row": 0, "cols": [0], "fps": 1.0, "loop": false},
			"lighting": {"row": 0, "cols": [1, 2], "fps": 1.0, "loop": false},
			"lit": {"row": 0, "cols": [3, 4, 5], "fps": 6.0},
		})
		sprite.offset = Vector2(0, -8)
	sprite.animation = "unlit"
	sprite.play()
	glow.enabled = false
	glow.texture_scale = circle_radius / LIGHT_TEXTURE_RADIUS
	warning.stream = WARNING_STREAM
	var stream: AudioStreamWAV = warning.stream
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	if flickering:
		glow.energy = randf_range(0.15, 1.0)
		sprite.speed_scale = 4.0
	elif lit:
		glow.energy = 0.95 + 0.05 * sin(_time * 7.0)
		sprite.speed_scale = 1.0


func lighting_started() -> void:
	progress = 0.0
	if not is_brazier:
		sprite.play("lighting")
		sprite.frame = 0
	queue_redraw()


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	if not is_brazier:
		sprite.frame = 0 if progress < 0.5 else 1
	queue_redraw()


func reset_progress() -> void:
	progress = 0.0
	if not lit:
		sprite.play("unlit")
	queue_redraw()


func light(silent: bool = false) -> void:
	lit = true
	progress = 0.0
	flickering = false
	warning.stop()
	glow.enabled = true
	sprite.speed_scale = 1.0
	sprite.play("lit")
	queue_redraw()
	if not silent:
		Game.play_sfx("lamp_lit")
		if not is_brazier:
			Game.on_lamp_lit(self)
	changed.emit(self)


func snuff() -> void:
	if not lit:
		return
	lit = false
	flickering = false
	warning.stop()
	glow.enabled = false
	sprite.speed_scale = 1.0
	sprite.play("unlit")
	Game.play_sfx("fizzle", 0.7)
	if not is_brazier:
		Game.on_lamp_snuffed(self)
	changed.emit(self)


func set_flicker(on: bool) -> void:
	if flickering == on:
		return
	flickering = on
	if on and lit:
		warning.play()
	else:
		warning.stop()
		sprite.speed_scale = 1.0


func contains(pos: Vector2) -> bool:
	return lit and global_position.distance_to(pos) <= circle_radius


func _draw() -> void:
	if progress <= 0.0 or lit:
		return
	var top := -30.0 if not is_brazier else -14.0
	draw_rect(Rect2(-9, top, 18, 4), Color(0.05, 0.05, 0.1, 0.85))
	draw_rect(Rect2(-8, top + 1, 16.0 * progress, 2), Color(1.0, 0.85, 0.4))
