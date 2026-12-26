class_name Maren
extends Node2D

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	sprite.sprite_frames = Frames.build(preload("res://art/maren.png"), Vector2i(32, 32), {
		"idle": {"row": 0, "cols": [0, 1], "fps": 1.5},
	})
	sprite.offset = Vector2(0, -12)
	sprite.play("idle")
	sprite.frame = randi_range(0, 1)


func talk() -> void:
	Game.say(Game.next_maren_line())
	Game.play_sfx("maren_talk")
