class_name Enemy
extends CharacterBody2D

signal died(enemy: Enemy)
signal health_changed(current: int, maximum: int)

const FLASH_SHADER := preload("res://shaders/flash.gdshader")
const EMBER_SCENE := preload("res://scenes/pickups/ember.tscn")
const FLASK_SCENE := preload("res://scenes/pickups/flask.tscn")
const SPARK_SCENE := preload("res://scenes/hit_spark.tscn")

@export var stats: EnemyStats
@export var drops_enabled := true

var health := 1
var dead := false
var stun_timer := 0.0
var knock_velocity := Vector2.ZERO
var knock_timer := 0.0
var flash_timer := 0.0
var world: DistrictBuilder
var flash_material: ShaderMaterial
var facing_left := false
var separation_radius := 10.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shape: CollisionShape2D = $Shape
@onready var hurtbox: Area2D = $Hurtbox
@onready var touch_hitbox: HitArea = $TouchHitbox


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	health = stats.health
	collision_layer = 8
	collision_mask = 1 if stats.crosses_water else 3
	var body := RectangleShape2D.new()
	body.size = stats.body_size * stats.scale
	shape.shape = body
	separation_radius *= stats.scale
	sprite.sprite_frames = _build_frames()
	sprite.offset = stats.sprite_offset
	sprite.scale = Vector2(stats.scale, stats.scale)
	sprite.modulate = stats.tint
	sprite.animation = _start_animation()
	sprite.play()
	var touch_shape := RectangleShape2D.new()
	touch_shape.size = stats.body_size * stats.scale
	touch_hitbox.get_node("Shape").shape = touch_shape
	touch_hitbox.damage = stats.damage
	touch_hitbox.enabled = stats.touch_damage
	flash_material = ShaderMaterial.new()
	flash_material.shader = FLASH_SHADER
	sprite.material = flash_material
	_setup()
	health_changed.emit(health, stats.health)


func _build_frames() -> SpriteFrames:
	return Frames.build(preload("res://art/enemies.png"), Vector2i(32, 32), {})


func _start_animation() -> String:
	return "walk"


func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _after_move(_delta: float) -> void:
	pass


func _on_stunned(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if dead:
		return
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			flash_material.set_shader_parameter("flash", 0.0)
	if knock_timer > 0.0:
		knock_timer -= delta
		velocity = knock_velocity
		if knock_timer <= 0.0:
			velocity = Vector2.ZERO
			_on_knockback_end()
	elif stun_timer > 0.0:
		stun_timer -= delta
		velocity = Vector2.ZERO
		_on_stunned(delta)
		if stun_timer <= 0.0:
			_on_stun_end()
	else:
		_tick(delta)
	move_and_slide()
	_after_move(delta)
	_separate()


func _separate() -> void:
	if world == null or dead or not _separation_pushed():
		return
	for other in world.enemies:
		if other == self or not is_instance_valid(other) or other.dead:
			continue
		var offset := global_position - other.global_position
		var min_distance := separation_radius + other.separation_radius
		var distance := offset.length()
		if distance >= min_distance:
			continue
		var dir := offset / distance if distance > 0.001 else Vector2.from_angle(randf() * TAU)
		move_and_collide(dir * (min_distance - distance) * 0.5)


func _separation_pushed() -> bool:
	return true


func player() -> Player:
	if Game.player == null or not is_instance_valid(Game.player) or Game.player.state == Player.State.DEAD:
		return null
	return Game.player


func player_distance() -> float:
	var target := player()
	if target == null:
		return INF
	return global_position.distance_to(target.global_position)


func _can_be_hurt(_source: String) -> bool:
	return true


func _damage_multiplier() -> float:
	return 1.0


func take_damage(amount: int, from: Vector2, source: String = "pole") -> void:
	if dead or not _can_be_hurt(source):
		return
	health -= int(round(amount * _damage_multiplier()))
	flash_timer = 0.1
	flash_material.set_shader_parameter("flash", 1.0)
	health_changed.emit(maxi(0, health), stats.health)
	spawn_spark(global_position + Vector2(0, -8))
	if health <= 0:
		_die()
		return
	_on_hurt(from, source)
	if source == "pole":
		var away := (global_position - from).normalized()
		knock(away * 100.0, 0.15)


func spawn_spark(at: Vector2) -> void:
	var spark: Node2D = SPARK_SCENE.instantiate()
	spark.global_position = at
	world.add_child(spark)


func _on_hurt(_from: Vector2, _source: String) -> void:
	pass


func _on_knockback_end() -> void:
	pass


func _on_stun_end() -> void:
	pass


func knock(velocity_value: Vector2, duration: float) -> void:
	knock_velocity = velocity_value
	knock_timer = duration


func stun(duration: float) -> void:
	stun_timer = maxf(stun_timer, duration)


func take_flare_hit(from: Vector2) -> void:
	take_damage(2, from, "flare")
	if not dead:
		stun(1.5)


func _die() -> void:
	dead = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	hurtbox.set_deferred("monitorable", false)
	touch_hitbox.enabled = false
	touch_hitbox.set_deferred("monitorable", false)
	shape.set_deferred("disabled", true)
	_drop_loot()
	Game.play_sfx("enemy_die", randf_range(0.9, 1.1))
	died.emit(self)
	_play_death()
	await sprite.animation_finished
	if not is_inside_tree():
		queue_free()
		return
	for i in 6:
		await get_tree().physics_frame
	queue_free()


func _play_death() -> void:
	sprite.play("death")


func _drop_loot() -> void:
	if not drops_enabled or world == null:
		return
	var remaining := stats.embers
	while remaining > 0:
		var value := 2 if remaining >= 4 else 1
		remaining -= value
		var ember: Node2D = EMBER_SCENE.instantiate()
		ember.value = value
		_spawn_pickup(ember)
	if randf() < stats.oil_drop_chance:
		_spawn_pickup(FLASK_SCENE.instantiate())


func _spawn_pickup(pickup: Node2D) -> void:
	pickup.global_position = global_position + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	world.add_child(pickup)


func face_direction(dir: Vector2) -> void:
	if absf(dir.x) > 0.05:
		facing_left = dir.x < 0.0
		sprite.flip_h = facing_left


func play_anim(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)
