class_name DistrictBuilder
extends Node2D

signal gate_opened

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MOTE_SCENE := preload("res://scenes/enemies/mote.tscn")
const HOUND_SCENE := preload("res://scenes/enemies/hound.tscn")
const SNUFFER_SCENE := preload("res://scenes/enemies/snuffer.tscn")
const BOSS_SCENE := preload("res://scenes/enemies/boss.tscn")
const LAMP_SCENE := preload("res://scenes/lamp.tscn")
const BRAZIER_SCENE := preload("res://scenes/brazier.tscn")
const GATE_SCENE := preload("res://scenes/gate.tscn")
const MAREN_SCENE := preload("res://scenes/maren.tscn")
const FLASK_SCENE := preload("res://scenes/pickups/flask.tscn")
const HEART_SCENE := preload("res://scenes/pickups/heart_pickup.tscn")

const WATER_FRAME_TIME := 0.5
const VARIANT_CHANCE := 10
const CELLAR_BURN_TIME := 30.0

var index := 0
var lamps: Array[Lamp] = []
var puzzles: PuzzleObjects
var waves: WaveDirector
var gate: Gate = null
var maren: Maren = null
var boss: Boss = null
var player_spawn := Vector2.ZERO
var nav: AStarGrid2D
var ground: TileMapLayer
var solid: TileMapLayer
var water: TileMapLayer
var enemies: Array[Enemy] = []
var _water_cells: Array[Vector2i] = []
var _water_flip := false
var _water_timer := 0.0


func _ready() -> void:
	y_sort_enabled = true
	var tile_set := GameTiles.build_tileset()
	ground = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tile_set
	ground.z_index = -2
	solid = TileMapLayer.new()
	solid.name = "Solid"
	solid.tile_set = tile_set
	solid.y_sort_enabled = true
	water = TileMapLayer.new()
	water.name = "Water"
	water.tile_set = tile_set
	water.z_index = -1
	add_child(ground)
	add_child(water)
	add_child(solid)
	puzzles = PuzzleObjects.new()
	puzzles.name = "Puzzles"
	add_child(puzzles)


func _process(delta: float) -> void:
	if _water_cells.is_empty():
		return
	_water_timer += delta
	if _water_timer < WATER_FRAME_TIME:
		return
	_water_timer = 0.0
	_water_flip = not _water_flip
	var tile := GameTiles.WATER_B if _water_flip else GameTiles.WATER_A
	for cell in _water_cells:
		water.set_cell(cell, 0, tile)


func build(district: int, lamp_id: int) -> Player:
	index = district
	_clear()
	puzzles.setup(self)
	var rows := Districts.rows(index)
	var size := Districts.size(index)
	_setup_nav(size)
	for y in size.y:
		for x in size.x:
			var ch := rows[y][x]
			var cell := Vector2i(x, y)
			_place_tiles(ch, cell, rows)
			nav.set_point_solid(cell, Districts.blocks_walking(ch) or ch == "G" or ch == "z")
			_spawn_entity(ch, cell)
	_restore_state()
	for letter: String in Game.lowered_bridges.get(index, []):
		puzzles.lower_bridge(letter, true)
	_refresh_gate()
	if index == Districts.LAST_TOLL:
		waves = WaveDirector.new()
		waves.name = "Waves"
		waves.world = self
		add_child(waves)
		waves.start(Game.wave)
	return _spawn_player(size, lamp_id)


func _clear() -> void:
	for child in get_children():
		if child == ground or child == solid or child == water or child == puzzles:
			continue
		remove_child(child)
		child.queue_free()
	ground.clear()
	water.clear()
	solid.clear()
	lamps.clear()
	enemies.clear()
	_water_cells.clear()
	gate = null
	maren = null
	boss = null
	waves = null


func _setup_nav(size: Vector2i) -> void:
	nav = AStarGrid2D.new()
	nav.region = Rect2i(0, 0, size.x, size.y)
	nav.cell_size = Vector2(Districts.TILE, Districts.TILE)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()


func _place_tiles(ch: String, cell: Vector2i, rows: PackedStringArray) -> void:
	var variant := _variant_at(cell)
	match ch:
		"#":
			solid.set_cell(cell, 0, GameTiles.BRICK)
		"T":
			solid.set_cell(cell, 0, GameTiles.TREE)
		"R":
			solid.set_cell(cell, 0, GameTiles.ROCK)
		"F":
			solid.set_cell(cell, 0, GameTiles.FENCE)
		"H":
			solid.set_cell(cell, 0, GameTiles.ROOF)
		"W":
			solid.set_cell(cell, 0, GameTiles.WINDOW)
		"D":
			solid.set_cell(cell, 0, GameTiles.DOOR)
		"~":
			water.set_cell(cell, 0, GameTiles.WATER_A)
			_water_cells.append(cell)
		"a", "b", "c", "d":
			water.set_cell(cell, 0, GameTiles.WATER_A)
			_water_cells.append(cell)
		"x":
			solid.set_cell(cell, GameTiles.SOURCE_CRUMBLE, GameTiles.CRUMBLE_SOLID)
		"^":
			ground.set_cell(cell, GameTiles.SOURCE_PLATE, GameTiles.PLATE_UP)
		".":
			ground.set_cell(cell, 0, GameTiles.FLOWER if variant else GameTiles.GRASS)
		",":
			ground.set_cell(cell, 0, GameTiles.CRACKED_COBBLE if variant else GameTiles.COBBLE)
		"_":
			ground.set_cell(cell, 0, GameTiles.CRACKED_FLOOR if variant else GameTiles.FLOOR)
		"=":
			var vertical := Districts.at(index, cell + Vector2i.UP) == "~" and Districts.at(index, cell + Vector2i.DOWN) == "~"
			ground.set_cell(cell, 0, GameTiles.BRIDGE_UD if vertical else GameTiles.BRIDGE_LR)
		_:
			ground.set_cell(cell, 0, _inferred_ground(ch, cell, rows))


func _inferred_ground(ch: String, cell: Vector2i, rows: PackedStringArray) -> Vector2i:
	var variant := _variant_at(cell)
	var neighbours: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for offset in neighbours:
		var next := cell + offset
		if next.y < 0 or next.y >= rows.size() or next.x < 0 or next.x >= rows[0].length():
			continue
		var around: String = rows[next.y][next.x]
		if around == ".":
			return GameTiles.FLOWER if variant else GameTiles.GRASS
		if around == ",":
			return GameTiles.CRACKED_COBBLE if variant else GameTiles.COBBLE
		if around == "_":
			return GameTiles.CRACKED_FLOOR if variant else GameTiles.FLOOR
		if around == "=":
			return GameTiles.BRIDGE_LR
	if index == 4:
		return GameTiles.FLOOR
	if index == 1:
		return GameTiles.COBBLE
	return GameTiles.GRASS


func _variant_at(cell: Vector2i) -> bool:
	return posmod(cell.x * 73856093 ^ cell.y * 19349663, 100) < VARIANT_CHANCE


func _spawn_entity(ch: String, cell: Vector2i) -> void:
	var at := Districts.cell_center(cell)
	match ch:
		"P":
			player_spawn = at
		"L", "z", "1", "2", "3", "4":
			_add_lamp(ch, cell)
		"x":
			puzzles.add_crumble(cell)
		"O":
			puzzles.add_rock(cell)
		"^":
			puzzles.add_plate(cell)
		"*":
			puzzles.spawn_points.append(cell)
		"a", "b", "c", "d":
			puzzles.add_bridge_cell(ch, cell)
		"G":
			gate = GATE_SCENE.instantiate()
			gate.district = index
			gate.rotated = cell.x == 0 or cell.x == Districts.size(index).x - 1
			gate.position = at
			add_child(gate)
		"N":
			maren = MAREN_SCENE.instantiate()
			maren.position = at
			add_child(maren)
		"m":
			_add_enemy(MOTE_SCENE, at)
		"h":
			_add_enemy(HOUND_SCENE, at)
		"s":
			_add_enemy(SNUFFER_SCENE, at)
		"B":
			register_boss(_add_enemy(BOSS_SCENE, at))
		"o":
			var flask: Node2D = FLASK_SCENE.instantiate()
			flask.position = at
			add_child(flask)
		"+":
			var heart: Node2D = HEART_SCENE.instantiate()
			heart.position = at
			add_child(heart)


func _add_lamp(ch: String, cell: Vector2i) -> void:
	var lamp: Lamp = (BRAZIER_SCENE if ch == "z" else LAMP_SCENE).instantiate()
	lamp.id = lamps.size()
	lamp.position = Districts.cell_center(cell)
	if Districts.is_lamp_char(ch) and ch != "L":
		lamp.bridge = Districts.bridge_for_lamp(ch)
	if ch == "z" and index == Districts.CELLAR:
		lamp.starts_lit = false
		lamp.burn_time = CELLAR_BURN_TIME
	lamp.changed.connect(_on_lamp_changed)
	add_child(lamp)
	lamps.append(lamp)


func register_boss(target: Boss) -> void:
	boss = target
	boss.health_changed.connect(func(current: int, maximum: int) -> void: Game.on_boss_health(current, maximum))
	boss.defeated.connect(Game.on_boss_died)


func spawn_enemy(scene: PackedScene, at: Vector2) -> Enemy:
	return _add_enemy(scene, at)


func add_water_cell(cell: Vector2i) -> void:
	_water_cells.append(cell)


func remove_water_cell(cell: Vector2i) -> void:
	_water_cells.erase(cell)


func _add_enemy(scene: PackedScene, at: Vector2) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = at
	enemy.world = self
	add_child(enemy)
	enemies.append(enemy)
	enemy.died.connect(func(who: Enemy) -> void: enemies.erase(who))
	return enemy


func _restore_state() -> void:
	for lamp in lamps:
		if not lamp.is_brazier and Game.is_lamp_lit(index, lamp.id):
			lamp.light(true)


func _spawn_player(size: Vector2i, lamp_id: int) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	var at := player_spawn
	if lamp_id >= 0:
		for lamp in lamps:
			if lamp.id == lamp_id:
				at = lamp.global_position
	player.position = at
	player.world = self
	add_child(player)
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = size.x * Districts.TILE
	player.camera.limit_bottom = size.y * Districts.TILE
	player.camera.make_current()
	player.camera.force_update_scroll()
	return player


func _on_lamp_changed(lamp: Lamp) -> void:
	if lamp.lit and lamp.bridge != "":
		puzzles.lower_bridge(lamp.bridge)
	_refresh_gate()


func _refresh_gate() -> void:
	if gate == null or gate.open:
		return
	for lamp in lamps:
		if lamp.is_brazier and not puzzles.braziers_open_gate:
			continue
		if not lamp.lit:
			return
	if not puzzles.plates_pressed():
		return
	gate.set_open(true)
	gate_opened.emit()
	Game.on_gate_opened()


func lit_count() -> int:
	var count := 0
	for lamp in lamps:
		if lamp.is_brazier and not puzzles.snuffers_hunt_braziers:
			continue
		if lamp.lit:
			count += 1
	return count


func lit_light_at(pos: Vector2) -> Lamp:
	for lamp in lamps:
		if lamp.contains(pos):
			return lamp
	return null


func lamp_in_range(pos: Vector2, radius: float) -> Lamp:
	var best: Lamp = null
	var best_distance := radius
	for lamp in lamps:
		var distance := lamp.global_position.distance_to(pos)
		if distance <= best_distance:
			best = lamp
			best_distance = distance
	return best


func nearest_lit_lamp(pos: Vector2) -> Lamp:
	var best: Lamp = null
	var best_distance := INF
	for lamp in lamps:
		if (lamp.is_brazier and not puzzles.snuffers_hunt_braziers) or not lamp.lit:
			continue
		var distance := lamp.global_position.distance_to(pos)
		if distance < best_distance:
			best = lamp
			best_distance = distance
	return best


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	if nav == null:
		return result
	var start := Vector2i((from / Districts.TILE).floor())
	var goal := Vector2i((to / Districts.TILE).floor())
	if nav.is_point_solid(goal):
		goal = _nearest_open_cell(goal)
	if not nav.is_in_boundsv(start) or not nav.is_in_boundsv(goal):
		return result
	if nav.is_point_solid(start):
		start = _nearest_open_cell(start)
	var cells := nav.get_id_path(start, goal)
	for i in range(1, cells.size()):
		result.append(Districts.cell_center(cells[i]))
	if result.is_empty():
		result.append(to)
	return result


func _nearest_open_cell(cell: Vector2i) -> Vector2i:
	if not nav.is_point_solid(cell):
		return cell
	for radius in range(1, 4):
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var candidate := cell + Vector2i(x, y)
				if nav.is_in_boundsv(candidate) and not nav.is_point_solid(candidate):
					return candidate
	return cell
