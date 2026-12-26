class_name Flare
extends Node2D

const RADIUS := 48.0
const LIGHT_TEXTURE_RADIUS := 128.0

var _hit: Dictionary = {}
var _area: Area2D

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var light: PointLight2D = $Light


func _ready() -> void:
	z_index = -1
	sprite.sprite_frames = Frames.build(preload("res://art/flare.png"), Vector2i(96, 96), {
		"burst": {"row": 0, "cols": [0, 1, 2, 3], "fps": 12.0, "loop": false},
	})
	sprite.play("burst")
	sprite.animation_finished.connect(queue_free)
	light.texture_scale = RADIUS / LIGHT_TEXTURE_RADIUS
	light.energy = 1.6
	var tween := create_tween()
	tween.tween_property(light, "energy", 0.0, 0.35)
	_area = Area2D.new()
	_area.collision_layer = 16
	_area.collision_mask = 8
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collision.shape = circle
	_area.add_child(collision)
	add_child(_area)


func _physics_process(_delta: float) -> void:
	for area in _area.get_overlapping_areas():
		var enemy := area.get_parent() as Enemy
		if enemy == null or enemy.dead or _hit.has(enemy):
			continue
		_hit[enemy] = true
		enemy.take_flare_hit(global_position)
