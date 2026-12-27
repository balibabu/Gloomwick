class_name Brazier
extends Lamp


func _init() -> void:
	is_brazier = true
	light_time = 1.0


func _enter_tree() -> void:
	is_brazier = true
	light_time = 1.0


func _ready() -> void:
	super()
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(10, 6)
	collision.shape = box
	body.add_child(collision)
	add_child(body)
	if starts_lit:
		light(true)
