class_name Flask
extends Pickup

const OIL := 30.0


func _setup() -> void:
	sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
		"idle": {"row": 1, "cols": [0, 1], "fps": 4.0},
	})
	sprite.play("idle")


func collect(target: Player) -> void:
	target.refill_oil(OIL)
	Game.play_sfx("flask")
	super(target)
