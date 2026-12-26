class_name Snuffer
extends Enemy

enum SState { SLEEP, WANDER, WALK, SNUFFING, FLEE, THROWING }

const SOOT_SCENE := preload("res://scenes/soot_ball.tscn")
const ARRIVE_DISTANCE := 10.0

var sstate: int = SState.SLEEP
var _timer := 0.0
var _throw_timer := 0.0
var _repath_timer := 0.0
var _wander_timer := 0.0
var _wander_dir := Vector2.RIGHT
var _path: PackedVector2Array = []
var _path_index := 0
var _target_lamp: Lamp = null


func _build_frames() -> SpriteFrames:
	return Frames.build(preload("res://art/enemies.png"), Vector2i(32, 32), {
		"walk": {"row": 5, "cols": [0, 1, 2, 3], "fps": 6.0},
		"snuffing": {"row": 6, "cols": [0, 1], "fps": 4.0},
		"throwing": {"row": 6, "cols": [2, 3], "fps": 6.0, "loop": false},
		"death": {"row": 7, "cols": [0, 1, 2, 3], "fps": 8.0, "loop": false},
	})


func _start_animation() -> String:
	return "walk"


func _setup() -> void:
	sprite.pause()
	sprite.frame = 0


func _tick(delta: float) -> void:
	var target := player()
	var threatened := target != null and player_distance() < stats.flee_range
	if sstate == SState.SLEEP:
		velocity = Vector2.ZERO
		if world != null and world.lit_count() > 0:
			_enter_walk()
		return
	if threatened and sstate != SState.FLEE and sstate != SState.THROWING:
		_interrupt()
		sstate = SState.FLEE
		_throw_timer = stats.throw_interval * 0.5
	match sstate:
		SState.FLEE:
			if target == null or player_distance() >= stats.flee_range:
				_enter_walk()
				return
			var away := (global_position - target.global_position).normalized()
			velocity = away * stats.flee_speed
			face_direction(-away)
			play_anim("walk")
			sprite.play()
			_throw_timer -= delta
			if _throw_timer <= 0.0:
				sstate = SState.THROWING
				_timer = stats.throw_windup
				velocity = Vector2.ZERO
				play_anim("throwing")
		SState.THROWING:
			velocity = Vector2.ZERO
			if target != null:
				face_direction(target.global_position - global_position)
			_timer -= delta
			if _timer <= 0.0:
				_throw_soot()
				_throw_timer = stats.throw_interval
				sstate = SState.FLEE if threatened else SState.WALK
				_repath_timer = 0.0
		SState.WALK:
			if target == null or not threatened:
				_follow_path(delta)
		SState.SNUFFING:
			velocity = Vector2.ZERO
			play_anim("snuffing")
			_timer -= delta
			if _timer <= 0.0:
				if _target_lamp != null and is_instance_valid(_target_lamp):
					_target_lamp.snuff()
				_target_lamp = null
				_enter_walk()
		SState.WANDER:
			_wander_timer -= delta
			if _wander_timer <= 0.0:
				_wander_timer = randf_range(stats.drift_min, stats.drift_max)
				_wander_dir = Vector2.from_angle(randf() * TAU)
			velocity = _wander_dir * stats.speed
			face_direction(_wander_dir)
			play_anim("walk")
			sprite.play()
			if world != null and world.lit_count() > 0:
				_enter_walk()


func _enter_walk() -> void:
	sstate = SState.WALK
	_repath_timer = 0.0
	_path = []
	_target_lamp = null
	sprite.play()


func _follow_path(delta: float) -> void:
	if world == null:
		return
	if _target_lamp == null or not is_instance_valid(_target_lamp) or not _target_lamp.lit:
		_target_lamp = world.nearest_lit_lamp(global_position)
		_path = []
		_repath_timer = 0.0
	if _target_lamp == null:
		sstate = SState.WANDER
		return
	var goal := _target_lamp.global_position
	if global_position.distance_to(goal) <= ARRIVE_DISTANCE:
		_start_snuffing()
		return
	_repath_timer -= delta
	if _path.is_empty() or _repath_timer <= 0.0:
		_path = world.find_path(global_position, goal)
		_path_index = 0
		_repath_timer = stats.repath_interval
	var step := goal
	while _path_index < _path.size() and global_position.distance_to(_path[_path_index]) <= 3.0:
		_path_index += 1
	if _path_index < _path.size():
		step = _path[_path_index]
	var dir := (step - global_position).normalized()
	velocity = dir * stats.speed
	face_direction(dir)
	play_anim("walk")
	sprite.play()


func _start_snuffing() -> void:
	sstate = SState.SNUFFING
	_timer = stats.snuff_time
	velocity = Vector2.ZERO
	play_anim("snuffing")
	if _target_lamp != null:
		_target_lamp.set_flicker(true)
		face_direction(_target_lamp.global_position - global_position)


func _throw_soot() -> void:
	var target := player()
	var direction := facing_left_velocity()
	if target != null:
		direction = (target.global_position - global_position).normalized()
	var ball: SootBall = SOOT_SCENE.instantiate()
	ball.direction = direction
	ball.speed = stats.soot_speed
	ball.lifetime = stats.soot_lifetime
	ball.damage = stats.damage
	ball.global_position = global_position + direction * 8.0 + Vector2(0, -6)
	world.add_child(ball)
	Game.play_sfx("soot_throw", randf_range(0.9, 1.1))


func facing_left_velocity() -> Vector2:
	return Vector2.LEFT if facing_left else Vector2.RIGHT


func _interrupt() -> void:
	if sstate == SState.SNUFFING and _target_lamp != null and is_instance_valid(_target_lamp):
		_target_lamp.set_flicker(false)
		_target_lamp = null
		_timer = 0.0


func _on_hurt(_from: Vector2, _source: String) -> void:
	_interrupt()
	if sstate == SState.SNUFFING:
		_enter_walk()


func _on_stun_end() -> void:
	if sstate == SState.SLEEP:
		return
	_enter_walk()
