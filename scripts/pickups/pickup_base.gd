class_name Pickup
extends Area2D

var value := 1
var _scatter := Vector2.ZERO
var _collected := false

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	_scatter = Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0))
	body_entered.connect(_on_body_entered)
	_setup()


func _setup() -> void:
	pass


func _physics_process(delta: float) -> void:
	if _scatter.length_squared() > 4.0:
		position += _scatter * delta
		_scatter = _scatter.lerp(Vector2.ZERO, minf(1.0, 8.0 * delta))


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body is Player:
		return
	var target := body as Player
	if target.state == Player.State.DEAD:
		return
	_collected = true
	collect(target)


func collect(_target: Player) -> void:
	queue_free()
