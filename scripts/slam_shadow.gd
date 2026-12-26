class_name SlamShadow
extends Node2D

signal landed(at: Vector2)

var follow_time := 0.6
var wait_time := 0.4
var target: Node2D
var _elapsed := 0.0


func _ready() -> void:
	z_index = -1
	if target != null:
		global_position = target.global_position


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < follow_time:
		if target != null and is_instance_valid(target):
			global_position = target.global_position
	elif _elapsed >= follow_time + wait_time:
		landed.emit(global_position)
		queue_free()
