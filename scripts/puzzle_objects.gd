class_name PuzzleObjects
extends Node

var builder: DistrictBuilder
var crumbles: Array[CrumbleTile] = []
var rocks: Array[PushableRock] = []
var plates: Array[PressurePlate] = []
var spawn_points: Array[Vector2i] = []
var bridges: Dictionary = {}
var lowered: Array[String] = []
var braziers_open_gate := false
var snuffers_hunt_braziers := false
var _rock_cells: Dictionary = {}
var _crumble_cells: Dictionary = {}


func setup(owner_builder: DistrictBuilder) -> void:
	builder = owner_builder
	for child in get_children():
		remove_child(child)
		child.queue_free()
	crumbles.clear()
	rocks.clear()
	plates.clear()
	spawn_points.clear()
	bridges.clear()
	lowered.clear()
	braziers_open_gate = owner_builder.index == Districts.CELLAR
	snuffers_hunt_braziers = owner_builder.index == Districts.LAST_TOLL
	_rock_cells.clear()
	_crumble_cells.clear()


func add_crumble(cell: Vector2i) -> void:
	var tile := CrumbleTile.new()
	tile.cell = cell
	tile.puzzles = self
	add_child(tile)
	crumbles.append(tile)
	_crumble_cells[cell] = tile


func set_crumble(cell: Vector2i, art: Vector2i) -> void:
	builder.solid.set_cell(cell, GameTiles.SOURCE_CRUMBLE, art)
	builder.nav.set_point_solid(cell, art == GameTiles.CRUMBLE_BROKEN)


func add_rock(cell: Vector2i) -> void:
	var rock := PushableRock.new()
	rock.cell = cell
	rock.puzzles = self
	rock.position = Districts.cell_center(cell)
	add_child(rock)
	rocks.append(rock)
	_rock_cells[cell] = rock
	builder.nav.set_point_solid(cell, true)


func can_rock_enter(cell: Vector2i) -> bool:
	var ch := Districts.at(builder.index, cell)
	if Districts.blocks_walking(ch) or ch == "G" or ch == "z" or Districts.is_lamp_char(ch):
		return false
	if _rock_cells.has(cell) or _crumble_cells.has(cell):
		return false
	var centre := Districts.cell_center(cell)
	for enemy in builder.enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(centre) < 14.0:
			return false
	return true


func rock_moved(rock: PushableRock, to: Vector2i) -> void:
	_rock_cells.erase(rock.cell)
	_rock_cells[to] = rock
	builder.nav.set_point_solid(rock.cell, false)
	builder.nav.set_point_solid(to, true)
	rock.cell = to
	for plate in plates:
		plate.pressed = _rock_cells.has(plate.cell)


func rock_at(cell: Vector2i) -> PushableRock:
	return _rock_cells.get(cell)


func add_plate(cell: Vector2i) -> void:
	var plate := PressurePlate.new()
	plate.cell = cell
	plate.puzzles = self
	add_child(plate)
	plates.append(plate)


func plates_pressed() -> bool:
	for plate in plates:
		if not plate.pressed:
			return false
	return true


func gate_changed() -> void:
	builder._refresh_gate()


func add_bridge_cell(letter: String, cell: Vector2i) -> void:
	if not bridges.has(letter):
		bridges[letter] = [] as Array[Vector2i]
	bridges[letter].append(cell)


func lower_bridge(letter: String, silent: bool = false) -> void:
	if lowered.has(letter):
		return
	lowered.append(letter)
	var cells: Array[Vector2i] = bridges.get(letter, [])
	var vertical := _bridge_vertical(cells)
	for cell in cells:
		builder.ground.set_cell(cell, GameTiles.SOURCE_TILES, GameTiles.BRIDGE_UD if vertical else GameTiles.BRIDGE_LR)
		builder.water.erase_cell(cell)
		builder.remove_water_cell(cell)
		builder.nav.set_point_solid(cell, false)
	if silent:
		return
	Game.play_sfx("bridge")
	Game.on_bridge_lowered(builder.index, letter)


func is_safe_cell(cell: Vector2i) -> bool:
	var ch := Districts.at(builder.index, cell)
	if Districts.blocks_walking(ch) or ch == "G" or ch == "z" or Districts.is_lamp_char(ch):
		return false
	return not _rock_cells.has(cell) and not _crumble_cells.has(cell)


func _bridge_vertical(cells: Array[Vector2i]) -> bool:
	var lowest: Vector2i = cells[0]
	var highest: Vector2i = cells[0]
	for cell in cells:
		lowest = lowest.min(cell)
		highest = highest.max(cell)
	for x in range(lowest.x, highest.x + 1):
		if _walkable(Vector2i(x, lowest.y - 1)) or _walkable(Vector2i(x, highest.y + 1)):
			return true
	return false


func _walkable(cell: Vector2i) -> bool:
	var ch := Districts.at(builder.index, cell)
	return not Districts.blocks_walking(ch) and ch != "z" and not Districts.is_lamp_char(ch)
