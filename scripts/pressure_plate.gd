class_name PressurePlate
extends Node2D

var cell := Vector2i.ZERO
var puzzles: PuzzleObjects
var pressed := false: set = set_pressed


func set_pressed(value: bool) -> void:
	if pressed == value:
		return
	pressed = value
	puzzles.builder.ground.set_cell(cell, GameTiles.SOURCE_PLATE, GameTiles.PLATE_DOWN if pressed else GameTiles.PLATE_UP)
	if pressed:
		Game.play_sfx("plate")
	puzzles.gate_changed()
