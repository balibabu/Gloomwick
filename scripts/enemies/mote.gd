class_name Mote
extends Enemy

const LIT_MARGIN := 6.0

var _drift_dir := Vector2.RIGHT
var _drift_timer := 1.0
var _chasing := false
var _wobble_time := 0.0


func _build_frames() -> SpriteFrames:
	return Frames.build(preload("res://art/enemies.png"), Vector2i(32, 32), {
		"float": {"row": 0, "cols": [0, 1, 2, 3], "fps": 6.0},
		"death": {"row": 1, "cols": [0, 1, 2, 3], "fps": 10.0, "loop": false},
	})


func _start_animation() -> String:
	return "float"


func _setup() -> void:
	_drift_timer = randf_range(stats.drift_min, stats.drift_max)
	_drift_dir = Vector2.from_angle(randf() * TAU)
	sprite.frame = randi_range(0, 3)


func _tick(delta: float) -> void:
	var target := player()
	var chase_range := stats.chase_extra
	if target != null:
		chase_range += target.light_radius
	var distance := player_distance()
	if _chasing:
		if target == null or distance > chase_range + stats.give_up_extra:
			_chasing = false
	elif target != null and distance < chase_range and not _in_lit_circle():
		_chasing = true
	if _chasing and target != null:
		_wobble_time += delta
		var dir := (target.global_position - global_position).normalized()
		var wobble := dir.orthogonal() * sin(_wobble_time * TAU) * stats.wobble_speed
		velocity = _slide_along_lit_circles(dir * stats.speed + wobble)
		face_direction(dir)
	else:
		_drift_timer -= delta
		if _drift_timer <= 0.0:
			_drift_timer = randf_range(stats.drift_min, stats.drift_max)
			_drift_dir = Vector2.from_angle(randf() * TAU)
		velocity = _slide_along_lit_circles(_drift_dir * stats.speed * 0.5)
		face_direction(_drift_dir)
	play_anim("float")


func _slide_along_lit_circles(move: Vector2) -> Vector2:
	if world == null:
		return move
	for lamp in world.lamps:
		if not lamp.lit:
			continue
		var out := global_position - lamp.global_position
		var distance := out.length()
		if distance < 0.001 or distance >= lamp.circle_radius + LIT_MARGIN:
			continue
		var inward := -out / distance
		var into := move.dot(inward)
		if into > 0.0:
			move -= inward * into
	return move


func _in_lit_circle() -> bool:
	return world != null and world.lit_light_at(global_position) != null


func _after_move(_delta: float) -> void:
	if world == null:
		return
	for lamp in world.lamps:
		if not lamp.lit:
			continue
		var offset := global_position - lamp.global_position
		var distance := offset.length()
		if distance < lamp.circle_radius and distance > 0.001:
			global_position = lamp.global_position + offset / distance * lamp.circle_radius
