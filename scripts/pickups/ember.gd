class_name Ember
extends Pickup

const ATTRACT_RANGE := 24.0
const MAX_SPEED := 180.0
const ACCEL := 420.0

var _speed := 0.0


func _setup() -> void:
	sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
		"sparkle": {"row": 0, "cols": [0, 1, 2, 3], "fps": 8.0},
	})
	sprite.play("sparkle")
	sprite.frame = randi_range(0, 3)


func _physics_process(delta: float) -> void:
	super(delta)
	if _collected:
		return
	var target := Game.player
	if target == null or target.state == Player.State.DEAD:
		return
	var distance := global_position.distance_to(target.global_position)
	if distance <= ATTRACT_RANGE:
		_speed = minf(_speed + ACCEL * delta, MAX_SPEED)
		global_position += (target.global_position - global_position).normalized() * _speed * delta
		if distance <= 6.0:
			_collected = true
			collect(target)
	else:
		_speed = 0.0


func collect(target: Player) -> void:
	Game.add_embers(value)
	Game.play_sfx("ember", randf_range(0.95, 1.1))
	super(target)
