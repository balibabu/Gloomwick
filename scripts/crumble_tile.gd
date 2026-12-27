class_name CrumbleTile
extends Node2D

enum State { SOLID, SHAKING, BROKEN }

const SHAKE_TIME := 0.6
const RETURN_TIME := 6.0

var cell := Vector2i.ZERO
var puzzles: PuzzleObjects
var state: int = State.SOLID
var _timer := 0.0


func _physics_process(delta: float) -> void:
	match state:
		State.SOLID:
			if _player_on():
				state = State.SHAKING
				_timer = SHAKE_TIME
				puzzles.set_crumble(cell, GameTiles.CRUMBLE_SHAKING)
				Game.play_sfx("crumble", randf_range(0.9, 1.1))
		State.SHAKING:
			_timer -= delta
			if _timer <= 0.0:
				_break()
		State.BROKEN:
			_timer -= delta
			if _timer <= 0.0:
				state = State.SOLID
				puzzles.set_crumble(cell, GameTiles.CRUMBLE_SOLID)


func _player_on() -> bool:
	var target := Game.player
	return target != null and is_instance_valid(target) and target.state != Player.State.DEAD and target.cell() == cell


func _break() -> void:
	state = State.BROKEN
	_timer = RETURN_TIME
	puzzles.set_crumble(cell, GameTiles.CRUMBLE_BROKEN)
	Game.play_sfx("crumble_break")
	if _player_on():
		Game.player.fall_through()
