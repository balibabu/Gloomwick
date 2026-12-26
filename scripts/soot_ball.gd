class_name SootBall
extends Area2D

const SPARK_SCENE := preload("res://scenes/hit_spark.tscn")

var direction := Vector2.RIGHT
var speed := 90.0
var damage := 1
var lifetime := 2.0

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	collision_layer = 32
	collision_mask = 1 | 4
	sprite.sprite_frames = Frames.build(preload("res://art/objects.png"), Vector2i(16, 16), {
		"fly": {"row": 2, "cols": [0, 1], "fps": 8.0},
	})
	sprite.play("fly")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_hit(body)
	else:
		_break()


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target is Player:
		_hit(target)


func _hit(target: Node2D) -> void:
	(target as Player).take_damage(damage, global_position)
	_break()


func _break() -> void:
	var spark: Node2D = SPARK_SCENE.instantiate()
	spark.global_position = global_position
	var parent := get_parent()
	if parent != null:
		parent.add_child(spark)
	queue_free()
