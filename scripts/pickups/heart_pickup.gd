class_name HeartPickup
extends Pickup

const HEAL := 2


func _setup() -> void:
	sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
		"idle": {"row": 1, "cols": [2, 3], "fps": 4.0},
	})
	sprite.play("idle")


func collect(target: Player) -> void:
	target.heal(HEAL)
	Game.play_sfx("heart")
	super(target)
