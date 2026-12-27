class_name WarningPuff
extends Node2D

const RING := Color(0.82, 0.3, 0.36)

var duration := 1.0
var _elapsed := 0.0


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress := _elapsed / duration
	var radius := 3.0 + 9.0 * progress
	var alpha := 0.3 + 0.7 * progress
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(RING, alpha), 2.0)
	var pulse := radius * 0.45 * (0.6 + 0.4 * sin(_elapsed * 18.0))
	draw_circle(Vector2.ZERO, pulse, Color(RING, alpha * 0.45))
