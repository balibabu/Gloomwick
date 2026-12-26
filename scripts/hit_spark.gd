class_name HitSpark
extends Node2D

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	z_index = 1
	sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
		"spark": {"row": 2, "cols": [2, 3], "fps": 16.0, "loop": false},
	})
	sprite.play("spark")
	sprite.animation_finished.connect(queue_free)
