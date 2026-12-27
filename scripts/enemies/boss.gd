class_name Boss
extends Enemy

signal defeated

enum BState { WAITING, SLAM_LEAP, SLAM_AIR, SLAM_LAND, RING_WINDUP, RING_GAP, SUMMON, REST, CHASE, ROAR }
enum Move { SLAM, RING, SUMMON, REST, CHASE }

const SOOT_SCENE := preload("res://scenes/soot_ball.tscn")
const SHADOW_SCENE := preload("res://scenes/slam_shadow.tscn")
const MOTE_SCENE := preload("res://scenes/enemies/mote.tscn")
const SHROUD_COLOR := Color(0.45, 0.35, 0.75)
const GLOW_COLOR := Color(0.6, 0.45, 0.95)
const PHASE_1_PATTERN := [Move.SLAM, Move.SLAM, Move.REST]
const PHASE_2_PATTERN := [Move.SLAM, Move.RING, Move.SLAM, Move.SUMMON, Move.REST]
const PHASE_3_PATTERN := [Move.CHASE, Move.SLAM, Move.RING]
const PHASE_2_HEALTH := 20
const PHASE_3_HEALTH := 10
const ACTIVATE_RANGE := 80.0
const EDGE_MARGIN := 24.0
const LEAP_TIME := 0.3
const LEAP_OUT_TIME := 0.35
const LEAP_HEIGHT := 56.0
const LANDING_TIME := 0.25
const ROAR_TIME := 1.5
const SUMMON_TIME := 0.6
const SUMMON_COUNT := 2
const SUMMON_RADIUS := 28.0
const RING_LIFETIME := 2.5
const RING_SECOND_OFFSET := PI / 8.0
const RING_DAMAGE := 1
const FLARE_DAMAGE := 2

var bstate: int = BState.WAITING
var _phase := 1
var _timer := 0.0
var _air_time := 0.0
var _shroud_timer := 0.0
var _pattern: Array = PHASE_1_PATTERN
var _pattern_index := 0
var _summons: Array[Enemy] = []
var tint := Color.WHITE
var glow_color := GLOW_COLOR


func _build_frames() -> SpriteFrames:
	return Frames.build(preload("res://art/boss.png"), Vector2i(48, 48), {
		"idle": {"row": 0, "cols": [0, 1, 2, 3], "fps": 6.0},
		"leap": {"row": 1, "cols": [0, 1], "fps": 8.0},
		"landing": {"row": 1, "cols": [2, 3], "fps": 8.0, "loop": false},
		"rest": {"row": 2, "cols": [0, 1], "fps": 4.0},
		"cast": {"row": 2, "cols": [2, 3], "fps": 6.0},
		"death": {"row": 3, "cols": [0, 1, 2, 3], "fps": 8.0, "loop": false},
	})


func _start_animation() -> String:
	return "idle"


func _setup() -> void:
	separation_radius = 28.0
	touch_hitbox.shove = true
	var glow := PointLight2D.new()
	glow.texture = preload("res://art/light.png")
	glow.texture_scale = 0.3
	glow.color = glow_color
	glow.energy = 0.55
	glow.position = Vector2(0, -12)
	add_child(glow)


func _separation_pushed() -> bool:
	return false


func _tick(delta: float) -> void:
	if _shroud_timer > 0.0:
		_shroud_timer = maxf(0.0, _shroud_timer - delta)
		if _shroud_timer <= 0.0:
			_set_tint()
	var target := player()
	match bstate:
		BState.WAITING:
			velocity = Vector2.ZERO
			if target != null and player_distance() <= ACTIVATE_RANGE:
				Game.play_sfx("boss_roar")
				_start_move()
		BState.SLAM_LEAP:
			velocity = Vector2.ZERO
			if target != null:
				face_direction(target.global_position - global_position)
			_timer -= delta
			if _timer <= 0.0:
				_leap_offscreen()
		BState.SLAM_AIR:
			velocity = Vector2.ZERO
			_air_time = minf(_air_time + delta, LEAP_OUT_TIME)
			var progress := _air_time / LEAP_OUT_TIME
			sprite.position = Vector2(0.0, -LEAP_HEIGHT * progress)
			_set_tint()
			sprite.modulate.a = 1.0 - progress
			if progress >= 1.0:
				sprite.visible = false
		BState.SLAM_LAND:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_finish_move()
		BState.RING_WINDUP:
			velocity = Vector2.ZERO
			if target != null:
				face_direction(target.global_position - global_position)
			_timer -= delta
			if _timer <= 0.0:
				_fire_ring(0.0)
				bstate = BState.RING_GAP
				_timer = stats.ring_gap
		BState.RING_GAP:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_fire_ring(RING_SECOND_OFFSET)
				_finish_move()
		BState.SUMMON:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_summon_motes()
				_finish_move()
		BState.REST:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_finish_move()
		BState.CHASE:
			if target != null:
				var dir := (target.global_position - global_position).normalized()
				velocity = dir * stats.speed
				face_direction(dir)
			else:
				velocity = Vector2.ZERO
			play_anim("idle")
			_timer -= delta
			if _timer <= 0.0:
				_finish_move()
		BState.ROAR:
			velocity = Vector2.ZERO
			_timer -= delta
			if _timer <= 0.0:
				_pattern = PHASE_3_PATTERN
				_pattern_index = 0
				_start_move()


func _start_move() -> void:
	velocity = Vector2.ZERO
	match _pattern[_pattern_index]:
		Move.SLAM:
			bstate = BState.SLAM_LEAP
			_timer = LEAP_TIME
			play_anim("leap")
		Move.RING:
			bstate = BState.RING_WINDUP
			_timer = stats.ring_windup
			play_anim("cast")
		Move.SUMMON:
			bstate = BState.SUMMON
			_timer = SUMMON_TIME
			play_anim("cast")
		Move.REST:
			bstate = BState.REST
			_timer = stats.rest_time
			play_anim("rest")
		Move.CHASE:
			bstate = BState.CHASE
			_timer = stats.chase_time
			play_anim("idle")


func _finish_move() -> void:
	velocity = Vector2.ZERO
	if _phase == 1 and health <= PHASE_2_HEALTH:
		_phase = 2
		_pattern = PHASE_2_PATTERN
		_pattern_index = 0
	elif _phase == 2 and health <= PHASE_3_HEALTH:
		_enter_phase_3()
		return
	else:
		_pattern_index = (_pattern_index + 1) % _pattern.size()
	_start_move()


func _enter_phase_3() -> void:
	_phase = 3
	_shroud_timer = 0.0
	_set_tint()
	bstate = BState.ROAR
	_timer = ROAR_TIME
	play_anim("cast")
	Game.play_sfx("boss_roar")
	if world != null:
		for lamp in world.lamps:
			if lamp is Brazier or lamp.is_brazier:
				lamp.snuff()


func _leap_offscreen() -> void:
	bstate = BState.SLAM_AIR
	velocity = Vector2.ZERO
	_air_time = 0.0
	shape.set_deferred("disabled", true)
	touch_hitbox.enabled = false
	hurtbox.set_deferred("monitorable", false)
	var shadow: SlamShadow = SHADOW_SCENE.instantiate()
	shadow.global_position = global_position
	shadow.target = player()
	shadow.follow_time = stats.slam_follow
	shadow.wait_time = stats.slam_wait
	shadow.landed.connect(_on_shadow_landed)
	world.add_child(shadow)


func _on_shadow_landed(at: Vector2) -> void:
	if dead:
		return
	var landing := _clamp_landing(at)
	global_position = landing
	velocity = Vector2.ZERO
	shape.set_deferred("disabled", false)
	touch_hitbox.enabled = stats.touch_damage
	hurtbox.set_deferred("monitorable", true)
	sprite.visible = true
	sprite.position = Vector2.ZERO
	sprite.modulate.a = 1.0
	_set_tint()
	play_anim("landing")
	bstate = BState.SLAM_LAND
	_timer = LANDING_TIME
	var target := player()
	if target != null and target.global_position.distance_to(landing) <= stats.slam_radius:
		target.take_damage(stats.damage, landing)
	spawn_spark(landing + Vector2(-10.0, -4.0))
	spawn_spark(landing + Vector2(10.0, -4.0))
	Game.play_sfx("slam")


func _clamp_landing(at: Vector2) -> Vector2:
	if world == null:
		return at
	var bounds := Districts.world_size(world.index)
	var landing := Vector2(
		clampf(at.x, EDGE_MARGIN, bounds.x - EDGE_MARGIN),
		clampf(at.y, EDGE_MARGIN, bounds.y - EDGE_MARGIN)
	)
	if world.nav == null:
		return landing
	var cell := Vector2i((landing / Districts.TILE).floor())
	if not world.nav.is_point_solid(cell):
		return landing
	var best := landing
	var best_distance := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var candidate := cell + Vector2i(x, y)
			if not world.nav.is_in_boundsv(candidate) or world.nav.is_point_solid(candidate):
				continue
			var center := Districts.cell_center(candidate)
			var distance := center.distance_to(landing)
			if distance < best_distance:
				best_distance = distance
				best = center
	return best


func _fire_ring(offset: float) -> void:
	var count := int(stats.ring_count)
	for i in count:
		var direction := Vector2.from_angle(offset + TAU * float(i) / float(count))
		var ball: SootBall = SOOT_SCENE.instantiate()
		ball.direction = direction
		ball.speed = stats.ring_speed
		ball.damage = RING_DAMAGE
		ball.lifetime = RING_LIFETIME
		ball.global_position = global_position + direction * 12.0 + Vector2(0.0, -8.0)
		world.add_child(ball)
	Game.play_sfx("soot_throw")


func _summon_motes() -> void:
	_prune_summons()
	var to_spawn := mini(SUMMON_COUNT, int(stats.max_summons) - _summons.size())
	if to_spawn <= 0:
		return
	for i in to_spawn:
		var mote: Enemy = MOTE_SCENE.instantiate()
		mote.drops_enabled = false
		mote.world = world
		mote.global_position = global_position + Vector2.from_angle(TAU * float(i) / float(to_spawn)) * SUMMON_RADIUS
		world.add_child(mote)
		_summons.append(mote)
		spawn_spark(mote.global_position)
	Game.play_sfx("summon")


func _prune_summons() -> void:
	var alive: Array[Enemy] = []
	for mote in _summons:
		if is_instance_valid(mote) and not mote.dead:
			alive.append(mote)
	_summons = alive


func _can_be_hurt(_source: String) -> bool:
	if _phase == 3:
		return _shroud_timer > 0.0
	return bstate == BState.REST


func take_flare_hit(from: Vector2) -> void:
	if dead:
		return
	if _phase == 3:
		_shroud_timer = stats.shroud_time
		_set_tint()
		Game.play_sfx("fizzle")
	take_damage(FLARE_DAMAGE, from, "flare")


func stun(_duration: float) -> void:
	pass


func knock(_velocity_value: Vector2, _duration: float) -> void:
	pass


func _play_death() -> void:
	sprite.visible = true
	sprite.position = Vector2.ZERO
	sprite.modulate = Color.WHITE
	sprite.play("death")
	await sprite.animation_finished
	defeated.emit()


func _is_shrouded() -> bool:
	return _phase == 3 and _shroud_timer <= 0.0


func _set_tint() -> void:
	var color := SHROUD_COLOR if _is_shrouded() else tint
	color.a = sprite.modulate.a
	sprite.modulate = color
