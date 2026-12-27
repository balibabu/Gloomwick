class_name PushableRock
extends CharacterBody2D

const SLIDE_TIME := 0.16
const TILESET_TEXTURE := preload("res://art/tiles.png")
const TINT := Color(1.0, 0.84, 0.64)

var cell := Vector2i.ZERO
var puzzles: PuzzleObjects
var sliding := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 2 | 8
	var sprite := Sprite2D.new()
	sprite.texture = Frames.region(TILESET_TEXTURE, Vector2i(16, 16), GameTiles.ROCK.y, GameTiles.ROCK.x)
	sprite.modulate = TINT
	add_child(sprite)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(14, 12)
	shape.shape = box
	add_child(shape)


func push(dir: Vector2) -> bool:
	if sliding:
		return false
	var target := cell + Vector2i(dir)
	if not puzzles.can_rock_enter(target):
		return false
	sliding = true
	puzzles.rock_moved(self, target)
	Game.play_sfx("rock_push", randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_property(self, "position", Districts.cell_center(target), SLIDE_TIME)
	tween.tween_callback(func() -> void: sliding = false)
	return true
