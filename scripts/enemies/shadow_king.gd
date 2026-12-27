class_name ShadowKing
extends Boss

const TINT := Color(0.8, 0.24, 0.24)
const GLOW := Color(0.95, 0.3, 0.3)
const ENRAGED_HEALTH := 20
const PATTERN := [Move.SLAM, Move.RING, Move.SUMMON, Move.REST]
const ENRAGED_PATTERN := [Move.SLAM, Move.SLAM, Move.SLAM, Move.RING, Move.SUMMON, Move.REST]


func _setup() -> void:
	super()
	tint = TINT
	glow_color = GLOW
	for child in get_children():
		if child is PointLight2D:
			child.color = glow_color
	_pattern = PATTERN
	_pattern_index = 0
	_set_tint()


func _finish_move() -> void:
	velocity = Vector2.ZERO
	var pattern: Array = ENRAGED_PATTERN if health <= ENRAGED_HEALTH else PATTERN
	if pattern != _pattern:
		_pattern = pattern
		_pattern_index = 0
	_pattern_index = (_pattern_index + 1) % _pattern.size()
	_start_move()


func _can_be_hurt(_source: String) -> bool:
	return bstate == BState.REST


func take_flare_hit(from: Vector2) -> void:
	if dead:
		return
	take_damage(FLARE_DAMAGE, from, "flare")
