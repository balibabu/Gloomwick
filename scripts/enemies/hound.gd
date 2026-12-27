class_name Hound
extends Enemy

enum HState { IDLE, STALK, WINDUP, CHARGE, TIRED, DIZZY }

var hstate: int = HState.IDLE
var _timer := 0.0
var _charge_dir := Vector2.RIGHT
var _aim_locked := false
var _charges_left := 0


func _build_frames() -> SpriteFrames:
	return Frames.build(preload("res://art/enemies.png"), Vector2i(32, 32), {
		"walk": {"row": 2, "cols": [0, 1, 2, 3], "fps": 8.0},
		"windup": {"row": 3, "cols": [0, 1], "fps": 8.0},
		"charge": {"row": 3, "cols": [2, 3], "fps": 10.0},
		"tired": {"row": 4, "cols": [0, 1], "fps": 4.0},
		"death": {"row": 4, "cols": [2, 3], "fps": 8.0, "loop": false},
	})


func _start_animation() -> String:
	return "walk"


func _setup() -> void:
	sprite.pause()
	face_direction(Vector2.LEFT if randf() < 0.5 else Vector2.RIGHT)


func _tick(delta: float) -> void:
	var target := player()
	var distance := player_distance()
	match hstate:
		HState.IDLE:
			velocity = Vector2.ZERO
			if target != null and distance < stats.aggro_range:
				_enter_stalk()
		HState.STALK:
			if target == null or distance > stats.aggro_range * 2.0:
				_enter_idle()
				return
			var to_target := target.global_position - global_position
			var dir := to_target.normalized()
			if distance > stats.stalk_distance + 4.0:
				velocity = dir * stats.speed
			elif distance < stats.stalk_distance - 4.0:
				velocity = -dir * stats.speed
			else:
				velocity = dir.orthogonal() * stats.speed * 0.4
			face_direction(dir)
			play_anim("walk")
			sprite.play()
			_timer -= delta
			if _timer <= 0.0:
				hstate = HState.WINDUP
				_timer = stats.windup_time
				_aim_locked = false
				_charges_left = stats.charges_in_a_row - 1
				velocity = Vector2.ZERO
				play_anim("windup")
				Game.play_sfx("hound_growl")
		HState.WINDUP:
			velocity = Vector2.ZERO
			if target == null:
				_enter_idle()
				return
			_timer -= delta
			if not _aim_locked:
				_charge_dir = (target.global_position - global_position).normalized()
				face_direction(_charge_dir)
				if _timer <= stats.aim_lock_before:
					_aim_locked = true
			if _timer <= 0.0:
				hstate = HState.CHARGE
				_timer = stats.charge_time
				play_anim("charge")
				touch_hitbox.damage = 2
				Game.play_sfx("hound_charge")
		HState.CHARGE:
			_timer -= delta
			velocity = _charge_dir * stats.charge_speed
			if _timer <= 0.0:
				if _charges_left > 0:
					_charges_left -= 1
					hstate = HState.WINDUP
					_timer = stats.windup_time * 0.6
					_aim_locked = false
					velocity = Vector2.ZERO
					play_anim("windup")
					Game.play_sfx("hound_charge")
				else:
					_end_charge(HState.TIRED, stats.tired_time)
		HState.TIRED, HState.DIZZY:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_enter_stalk()


func _enter_stalk() -> void:
	hstate = HState.STALK
	_timer = randf_range(stats.stalk_min, stats.stalk_max)
	_charges_left = stats.charges_in_a_row - 1


func _enter_idle() -> void:
	hstate = HState.IDLE
	velocity = Vector2.ZERO
	play_anim("walk")
	sprite.pause()
	sprite.frame = 0


func _end_charge(next: int, duration: float) -> void:
	hstate = next
	_timer = duration
	velocity = Vector2.ZERO
	touch_hitbox.damage = stats.damage
	play_anim("tired")
	sprite.play()


func _after_move(_delta: float) -> void:
	if hstate == HState.CHARGE and is_on_wall():
		spawn_spark(global_position + _charge_dir * 8.0)
		Game.play_sfx("hit", 0.8)
		_end_charge(HState.DIZZY, stats.dizzy_time)


func _damage_multiplier() -> float:
	return 2.0 if hstate == HState.TIRED or hstate == HState.DIZZY else 1.0


func _separation_pushed() -> bool:
	return hstate != HState.CHARGE


func knock(velocity_value: Vector2, duration: float) -> void:
	if hstate != HState.CHARGE:
		super(velocity_value, duration)


func stun(duration: float) -> void:
	if hstate != HState.CHARGE:
		super(duration)
