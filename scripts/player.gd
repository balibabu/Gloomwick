class_name Player
extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal oil_changed(current: float, maximum: float)
signal cooldowns_changed
signal interactable_changed(available: bool)
signal died

enum State { IDLE, MOVE, ATTACK, DASH, LIGHTING, HURT, DEAD }

const SPEED := 80.0
const DASH_SPEED := 220.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.6
const WINDUP := 0.08
const HITTING := 0.12
const AUTO_AIM_RANGE := 32.0
const RECOVERY := 0.15
const SWING_KNOCKBACK := 100.0
const SWING_KNOCKBACK_TIME := 0.15
const FLARE_COST := 25.0
const FLARE_RADIUS := 48.0
const FLARE_DAMAGE := 2
const FLARE_STUN := 1.5
const FLARE_COOLDOWN := 3.0
const HURT_KNOCKBACK := 120.0
const HURT_TIME := 0.2
const INVULN_TIME := 1.0
const SHOVE_SPEED := 110.0
const HITBOX_SIZE := Vector2(20, 16)
const HITBOX_REACH := 14.0
const INTERACT_RANGE := 20.0
const ROCK_PUSH_TIME := 0.25
const OIL_DRAIN := 1.0
const OIL_REFILL := 10.0
const LIGHT_BASE := 24.0
const LIGHT_RANGE := 72.0
const LIGHT_TEXTURE_RADIUS := 128.0
const FOG_BITE_INTERVAL := 5.0

const FLARE_SCENE := preload("res://scenes/flare.tscn")

var state: int = State.IDLE
var facing := Vector2.DOWN
var health := 6
var oil := 100.0
var light_radius := LIGHT_BASE + LIGHT_RANGE
var world: DistrictBuilder
var flare_cooldown := 0.0
var dash_cooldown := 0.0
var invulnerable := 0.0
var interactable := false
var _state_time := 0.0
var _cooling := -1
var _swing_hits: Array[Enemy] = []
var _dash_dir := Vector2.DOWN
var _knockback := Vector2.ZERO
var _fog_bite := 0.0
var _target_lamp: Lamp = null
var _last_oil_shown := -1.0
var _safe_position := Vector2.ZERO
var _push_rock: PushableRock = null
var _push_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/Shape
@onready var hurtbox: Area2D = $Hurtbox
@onready var light: PointLight2D = $Light
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite.sprite_frames = Frames.build(preload("res://art/player.png"), Vector2i(32, 32), {
		"idle_down": {"row": 0, "cols": [0, 1], "fps": 2.0},
		"idle_up": {"row": 1, "cols": [0, 1], "fps": 2.0},
		"idle_side": {"row": 2, "cols": [0, 1], "fps": 2.0},
		"walk_down": {"row": 3, "cols": [0, 1, 2, 3], "fps": 8.0},
		"walk_up": {"row": 4, "cols": [0, 1, 2, 3], "fps": 8.0},
		"walk_side": {"row": 5, "cols": [0, 1, 2, 3], "fps": 8.0},
		"swing_down": {"row": 6, "cols": [0, 1, 2], "fps": 3.0 / 0.35, "loop": false},
		"swing_up": {"row": 7, "cols": [0, 1, 2], "fps": 3.0 / 0.35, "loop": false},
		"swing_side": {"row": 8, "cols": [0, 1, 2], "fps": 3.0 / 0.35, "loop": false},
		"hurt": {"row": 9, "cols": [0], "fps": 1.0, "loop": false},
		"death": {"row": 10, "cols": [0, 1, 2, 3], "fps": 6.0, "loop": false},
	})
	sprite.animation = "idle_down"
	sprite.play()
	hitbox.monitoring = false
	health = Game.max_health()
	oil = float(Game.max_oil())
	_safe_position = global_position
	light.texture_scale = light_radius / LIGHT_TEXTURE_RADIUS
	health_changed.emit(health, Game.max_health())
	oil_changed.emit(oil, Game.max_oil())


func _process(_delta: float) -> void:
	if state == State.DEAD:
		return
	var blinking := invulnerable > 0.0 and state != State.DASH
	sprite.visible = not blinking or fmod(invulnerable, 0.16) < 0.08
	light.energy = 1.15 + 0.04 * sin(Time.get_ticks_msec() * 0.013)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_timers(delta)
	_update_oil(delta)
	_update_light(delta)
	match state:
		State.IDLE, State.MOVE:
			_tick_free(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DASH:
			_tick_dash(delta)
		State.LIGHTING:
			_tick_lighting(delta)
		State.HURT:
			_tick_hurt(delta)
	move_and_slide()
	_check_touch_damage(delta)
	_check_rock_push(delta)
	_update_safe_position()
	_update_prompt()


func _tick_timers(delta: float) -> void:
	flare_cooldown = maxf(0.0, flare_cooldown - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	var cooling := (1 if flare_cooldown > 0.0 else 0) | (2 if dash_cooldown > 0.0 else 0)
	if cooling != _cooling:
		_cooling = cooling
		cooldowns_changed.emit()


func _move_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _tick_free(_delta: float) -> void:
	var dir := _move_input()
	velocity = dir * SPEED
	if dir.length_squared() > 0.01:
		state = State.MOVE
		_set_facing(dir)
		_play("walk_" + _facing_name())
	else:
		state = State.IDLE
		_play("idle_" + _facing_name())
	if Input.is_action_just_pressed("attack"):
		_start_attack()
		return
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		_start_dash(dir)
		return
	if Input.is_action_just_pressed("flare"):
		_try_flare()
		return
	var lamp := _lamp_in_range()
	if lamp != null:
		if lamp.lit:
			if Input.is_action_just_pressed("interact"):
				Game.rest(lamp)
		elif Input.is_action_pressed("interact"):
			_start_lighting(lamp)
			return
	var maren: Maren = world.maren if world != null else null
	if maren != null and global_position.distance_to(maren.global_position) <= INTERACT_RANGE + 4.0:
		if Input.is_action_just_pressed("interact"):
			maren.talk()


func cell() -> Vector2i:
	return Vector2i((global_position / Districts.TILE).floor())


func fall_through() -> void:
	take_damage(1, Vector2.INF, true)
	if state == State.DEAD:
		return
	if state == State.LIGHTING:
		_cancel_lighting()
	global_position = _safe_position
	velocity = Vector2.ZERO
	_end_action()


func _update_safe_position() -> void:
	if world == null or state == State.DEAD or (state != State.IDLE and state != State.MOVE):
		return
	var current := cell()
	if world.puzzles.is_safe_cell(current):
		_safe_position = Districts.cell_center(current)


func _check_rock_push(delta: float) -> void:
	if state != State.IDLE and state != State.MOVE:
		_push_rock = null
		return
	var dir := _move_input()
	var rock: PushableRock = null
	for i in get_slide_collision_count():
		var body: Object = get_slide_collision(i).get_collider()
		if body is PushableRock:
			rock = body
	var cardinal := Vector2(signf(dir.x), 0.0) if absf(dir.x) >= absf(dir.y) else Vector2(0.0, signf(dir.y))
	if rock == null or dir.length_squared() < 0.25 or (rock.global_position - global_position).dot(cardinal) <= 0.0:
		_push_rock = null
		_push_time = 0.0
		return
	if rock != _push_rock:
		_push_rock = rock
		_push_time = 0.0
	_push_time += delta
	if _push_time >= ROCK_PUSH_TIME:
		_push_time = 0.0
		rock.push(cardinal)


func _facing_name() -> String:
	if facing.y < 0.0:
		return "up"
	if facing.y > 0.0:
		return "down"
	return "side"


func _set_facing(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		facing = Vector2.RIGHT if dir.x > 0.0 else Vector2.LEFT
	else:
		facing = Vector2.DOWN if dir.y > 0.0 else Vector2.UP
	sprite.flip_h = facing.x < 0.0


func _play(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)


func _start_attack() -> void:
	state = State.ATTACK
	_state_time = 0.0
	velocity = Vector2.ZERO
	_swing_hits.clear()
	_aim_at_nearest()
	_play("swing_" + _facing_name())
	_position_hitbox()
	Game.play_sfx("swing", randf_range(0.95, 1.05))


func _aim_at_nearest() -> void:
	if world == null or not Game.touch_controls_visible():
		return
	var best: Node2D = null
	var best_distance := AUTO_AIM_RANGE
	for enemy in world.enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var distance := global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if best != null:
		_set_facing(best.global_position - global_position)


func _position_hitbox() -> void:
	var offset := facing * HITBOX_REACH
	if facing.y == 0.0:
		offset = facing * (HITBOX_REACH + 2.0)
	hitbox.position = offset
	hitbox_shape.shape.size = Vector2(HITBOX_SIZE.y, HITBOX_SIZE.x) if facing.y != 0.0 else HITBOX_SIZE


func _tick_attack(delta: float) -> void:
	_state_time += delta
	velocity = Vector2.ZERO
	var hitting := _state_time >= WINDUP and _state_time < WINDUP + HITTING
	if hitting and not hitbox.monitoring:
		hitbox.monitoring = true
	elif not hitting and hitbox.monitoring:
		hitbox.monitoring = false
	if hitting:
		_process_hits()
	if _state_time >= WINDUP + HITTING + RECOVERY:
		_end_action()


func _process_hits() -> void:
	for area in hitbox.get_overlapping_areas():
		var enemy := area.get_parent() as Enemy
		if enemy == null or enemy.dead or _swing_hits.has(enemy):
			continue
		_swing_hits.append(enemy)
		enemy.take_damage(Game.pole_damage(), global_position, "pole")
		Game.play_sfx("hit", randf_range(0.9, 1.1))


func _start_dash(dir: Vector2) -> void:
	state = State.DASH
	_state_time = 0.0
	_dash_dir = dir.normalized() if dir.length_squared() > 0.01 else facing
	dash_cooldown = DASH_COOLDOWN
	_set_facing(_dash_dir)
	sprite.speed_scale = 2.0
	_play("walk_" + _facing_name())
	Game.play_sfx("dash")


func _tick_dash(delta: float) -> void:
	_state_time += delta
	velocity = _dash_dir * DASH_SPEED
	if _state_time >= DASH_TIME:
		sprite.speed_scale = 1.0
		_end_action()


func _try_flare() -> void:
	if flare_cooldown > 0.0:
		return
	if oil < FLARE_COST:
		Game.play_sfx("fizzle")
		return
	oil -= FLARE_COST
	flare_cooldown = FLARE_COOLDOWN
	Game.play_sfx("flare")
	var flare: Flare = FLARE_SCENE.instantiate()
	flare.global_position = global_position
	get_parent().add_child(flare)


func _start_lighting(lamp: Lamp) -> void:
	state = State.LIGHTING
	_state_time = 0.0
	_target_lamp = lamp
	velocity = Vector2.ZERO
	_set_facing(lamp.global_position - global_position)
	_play("idle_" + _facing_name())
	lamp.lighting_started()


func _tick_lighting(delta: float) -> void:
	velocity = Vector2.ZERO
	if _target_lamp == null or not is_instance_valid(_target_lamp) or _target_lamp.lit:
		_end_action()
		return
	if not Input.is_action_pressed("interact") or global_position.distance_to(_target_lamp.global_position) > INTERACT_RANGE + 4.0:
		_cancel_lighting()
		return
	_target_lamp.set_progress(_state_time / _target_lamp.light_time)
	_state_time += delta
	if _state_time >= _target_lamp.light_time:
		_target_lamp.light()
		_target_lamp = null
		_end_action()


func _cancel_lighting() -> void:
	if _target_lamp != null and is_instance_valid(_target_lamp):
		_target_lamp.reset_progress()
	_target_lamp = null
	_end_action()


func _tick_hurt(delta: float) -> void:
	_state_time += delta
	velocity = _knockback
	if _state_time >= HURT_TIME:
		velocity = Vector2.ZERO
		_end_action()


func _end_action() -> void:
	state = State.IDLE
	_state_time = 0.0
	hitbox.monitoring = false


func take_damage(amount: int, from: Vector2 = Vector2.INF, ignore_invulnerable: bool = false) -> bool:
	if state == State.DEAD or state == State.DASH:
		return false
	if not ignore_invulnerable and is_invulnerable():
		return false
	health = maxi(0, health - amount)
	health_changed.emit(health, Game.max_health())
	if state == State.LIGHTING:
		_cancel_lighting()
	hitbox.monitoring = false
	if from != Vector2.INF:
		var away := (global_position - from).normalized()
		_knockback = (away if away.length_squared() > 0.0 else -facing) * HURT_KNOCKBACK
		state = State.HURT
		_state_time = 0.0
		_play("hurt")
		Game.play_sfx("hurt")
	invulnerable = HURT_TIME + INVULN_TIME if from != Vector2.INF else INVULN_TIME
	if health <= 0:
		_die()
	return true


func is_invulnerable() -> bool:
	return state == State.DASH or invulnerable > 0.0


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	hitbox.monitoring = false
	sprite.visible = true
	sprite.speed_scale = 1.0
	_play("death")
	Game.play_sfx("death")
	died.emit()
	await sprite.animation_finished
	if not is_inside_tree():
		return
	for i in 30:
		await get_tree().physics_frame
	Game.handle_death()


func _check_touch_damage(delta: float) -> void:
	if state == State.DEAD:
		return
	for area in hurtbox.get_overlapping_areas():
		if area is HitArea and area.enabled:
			if area.shove:
				if state != State.DASH:
					move_and_collide((_shove_center(area) - global_position).normalized() * -SHOVE_SPEED * delta)
				continue
			if is_invulnerable():
				return
			take_damage(area.damage, area.global_position)
			return


func _shove_center(area: Area2D) -> Vector2:
	for child in area.get_children():
		if child is CollisionShape2D:
			return child.global_position
	return area.global_position


func _update_oil(delta: float) -> void:
	var maximum := float(Game.max_oil())
	var in_light := world != null and world.lit_light_at(global_position) != null
	if in_light:
		oil = minf(maximum, oil + OIL_REFILL * delta)
		_fog_bite = 0.0
	else:
		oil = maxf(0.0, oil - OIL_DRAIN * delta)
		if oil <= 0.0:
			_fog_bite += delta
			if _fog_bite >= FOG_BITE_INTERVAL:
				_fog_bite = 0.0
				take_damage(1, Vector2.INF, true)
	if absf(oil - _last_oil_shown) >= 0.25:
		_last_oil_shown = oil
		oil_changed.emit(oil, maximum)


func _update_light(delta: float) -> void:
	var maximum := float(Game.max_oil())
	var target := LIGHT_BASE + LIGHT_RANGE * (oil / maximum) + Game.light_bonus()
	light_radius = lerpf(light_radius, target, 1.0 - exp(-6.0 * delta))
	light.texture_scale = light_radius / LIGHT_TEXTURE_RADIUS


func apply_upgrades() -> void:
	health = mini(health, Game.max_health())
	health_changed.emit(health, Game.max_health())
	oil = minf(oil, float(Game.max_oil()))


func full_restore() -> void:
	health = Game.max_health()
	oil = float(Game.max_oil())
	health_changed.emit(health, Game.max_health())
	oil_changed.emit(oil, Game.max_oil())


func heal(amount: int) -> void:
	health = mini(Game.max_health(), health + amount)
	health_changed.emit(health, Game.max_health())


func refill_oil(amount: float) -> void:
	oil = minf(float(Game.max_oil()), oil + amount)
	oil_changed.emit(oil, Game.max_oil())


func _lamp_in_range() -> Lamp:
	if world == null:
		return null
	return world.lamp_in_range(global_position, INTERACT_RANGE)


func _update_prompt() -> void:
	var lamp := _lamp_in_range()
	var maren: Maren = world.maren if world != null else null
	var maren_near: bool = maren != null and global_position.distance_to(maren.global_position) <= INTERACT_RANGE + 4.0
	var near := lamp != null or maren_near
	if near != interactable:
		interactable = near
		interactable_changed.emit(near)
	var text := ""
	if state == State.IDLE or state == State.MOVE:
		if lamp != null:
			if lamp.lit:
				text = Game.prompt_text("TAP TO REST", "PRESS E TO REST")
			elif lamp.is_brazier:
				text = Game.prompt_text("HOLD TO RELIGHT", "HOLD E TO RELIGHT")
			else:
				text = Game.prompt_text("HOLD TO LIGHT", "HOLD E TO LIGHT")
		elif maren_near:
			text = Game.prompt_text("TAP TO TALK", "PRESS E TO TALK")
	Game.show_prompt(text)
