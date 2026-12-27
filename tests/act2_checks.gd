extends RefCounted


static func run(t: Node) -> void:
	print("-- act 2")
	await t.teardown_main()
	await _test_crypt(t)
	await _test_vault(t)
	await _test_cellar(t)
	await _test_locks(t)
	await _test_toll(t)
	await t.teardown_main()




static func _test_crypt(t: Node) -> void:
	var player: Player = await t.build_district(5)
	t.check(t._world.puzzles.crumbles.size() == 45 and t._world.lamps.size() == 2, "crypt has 45 crumbling tiles and two lamps (%d)" % t._world.puzzles.crumbles.size())
	t.check(t.enemies_of(Mote).size() == 3 and t.enemies_of(Hound).size() == 2, "crypt enemies")
	await _clear_enemies(t)
	var tile: CrumbleTile = t._world.puzzles.crumbles[0]
	t.check(tile.cell == Vector2i(8, 2) and not t._world.nav.is_point_solid(tile.cell), "crumbling tile starts walkable")
	t.check(t._world.solid.get_cell_source_id(tile.cell) == GameTiles.SOURCE_CRUMBLE and t._world.solid.get_cell_atlas_coords(tile.cell) == GameTiles.CRUMBLE_SOLID, "crumbling tile drawn solid")
	t.check(t._world.solid.get_cell_tile_data(tile.cell).get_collision_polygons_count(0) == 0 and t._world.solid.get_cell_tile_data(tile.cell).get_collision_polygons_count(1) == 0, "solid crumble tile is walkable")
	var safe: Vector2 = player.global_position
	player.global_position = Districts.cell_center(tile.cell)
	await t.frames(2)
	t.check(tile.state == CrumbleTile.State.SHAKING and t._world.solid.get_cell_atlas_coords(tile.cell) == GameTiles.CRUMBLE_SHAKING, "stepping on the tile shakes it")
	await t.frames(8)
	t.check(tile.state == CrumbleTile.State.SHAKING, "tile holds for 0.6 s")
	await t.frames(32)
	t.check(tile.state == CrumbleTile.State.BROKEN, "tile breaks after 0.6 s")
	t.check(t._world.nav.is_point_solid(tile.cell) and t._world.solid.get_cell_tile_data(tile.cell).get_collision_polygons_count(1) == 1, "broken tile is water for hounds and pathfinding")
	t.check(player.health == Game.max_health() - 1, "a tile breaking under you costs 1 health")
	t.check_near(player.global_position.x, safe.x, 0.01, "player returns to the last safe tile x")
	t.check_near(player.global_position.y, safe.y, 0.01, "player returns to the last safe tile y")
	await t.frames(370)
	t.check(tile.state == CrumbleTile.State.SOLID and not t._world.nav.is_point_solid(tile.cell), "tile returns after 6 s")
	for lamp in t._world.lamps:
		lamp.light(true)
	await t.frames(2)
	t.check(t._world.gate.open, "crypt gate opens with both lamps")


static func _test_vault(t: Node) -> void:
	var player: Player = await t.build_district(6)
	t.check(t._world.puzzles.rocks.size() == 3 and t._world.puzzles.plates.size() == 3 and t._world.lamps.size() == 3, "vault rocks, plates and lamps")
	await _clear_enemies(t)
	var rock: PushableRock = t._world.puzzles.rocks[0]
	var rock_b: PushableRock = t._world.puzzles.rocks[1]
	t.check(rock.cell == Vector2i(7, 5) and t._world.nav.is_point_solid(rock.cell), "rock blocks the cell it stands on")
	t.check(t._world.solid.get_cell_tile_data(rock.cell) == null and rock.get_child(0).modulate != Color.WHITE, "pushable rock is a tinted body, not scenery")
	t.check(not t._world.puzzles.can_rock_enter(Vector2i(7, 3)) and not t._world.puzzles.can_rock_enter(rock_b.cell), "rocks cannot enter walls or other rocks")
	player.global_position = Districts.cell_center(Vector2i(6, 5))
	Input.action_press("move_right")
	await t.frames(8)
	t.check(rock.cell == Vector2i(7, 5), "rock waits for a 0.25 s push")
	await t.frames(14)
	Input.action_release("move_right")
	await t.frames(15)
	t.check(rock.cell == Vector2i(8, 5), "walking into the rock for 0.25 s slides it one tile")
	player.global_position = Districts.cell_center(Vector2i(19, 5))
	Input.action_press("move_right")
	await t.frames(60)
	Input.action_release("move_right")
	await t.frames(15)
	t.check(rock_b.cell == Vector2i(21, 5), "rock stops before a wall")
	player.global_position = Districts.cell_center(Vector2i(8, 4))
	Input.action_press("move_down")
	await t.frames(22)
	Input.action_release("move_down")
	await t.frames(15)
	t.check(rock.cell == Vector2i(8, 6), "rock pushed down")
	player.global_position = Districts.cell_center(Vector2i(7, 6))
	Input.action_press("move_right")
	await t.frames(22)
	Input.action_release("move_right")
	await t.frames(15)
	t.check(rock.cell == Vector2i(9, 6) and t._world.puzzles.plates[0].pressed, "rock on the plate presses it")
	t.check(t._world.ground.get_cell_source_id(Vector2i(9, 6)) == GameTiles.SOURCE_PLATE and t._world.ground.get_cell_atlas_coords(Vector2i(9, 6)) == GameTiles.PLATE_DOWN, "plate drawn pressed")
	for lamp in t._world.lamps:
		lamp.light(true)
	await t.frames(2)
	t.check(not t._world.gate.open, "lamps alone do not open the vault gate")
	t._world.puzzles.rock_moved(rock_b, t._world.puzzles.plates[1].cell)
	t._world.puzzles.rock_moved(t._world.puzzles.rocks[2], t._world.puzzles.plates[2].cell)
	await t.frames(2)
	t.check(t._world.puzzles.plates_pressed() and t._world.gate.open, "rocks on all three plates plus the lamps open the gate")
	t.check(not t._world.puzzles.is_safe_cell(rock.cell), "a rock is not safe ground")
	t.check(t._world.puzzles.is_safe_cell(Vector2i(7, 6)) and t._world.puzzles.is_safe_cell(Vector2i(6, 2)), "plain floor is safe ground")


static func _test_cellar(t: Node) -> void:
	await t.build_district(7)
	t.check(t._world.lamps.size() == 4 and t._world.puzzles.plates.is_empty() and t._world.gate != null, "cellar has four braziers and a gate")
	await _clear_enemies(t)
	t.check(t._world.lamps.all(func(lamp: Lamp) -> bool: return lamp is Brazier and not lamp.lit), "cellar braziers start unlit")
	t.check(t._world.puzzles.braziers_open_gate and t._world.lamps[0].burn_time == 30.0 and t._world.lamps[0].light_time == 1.0, "cellar braziers need a 1 s hold and burn for 30 s")
	var brazier: Lamp = t._world.lamps[0]
	brazier.light(true)
	await t.frames(2)
	t.check(not t._world.gate.open, "one brazier is not enough")
	brazier._process(25.5)
	t.check(brazier.lit and brazier.burning_low(), "brazier flickers in its last 5 s")
	brazier._process(5.0)
	t.check(not brazier.lit, "brazier burns out after 30 s")
	for lamp in t._world.lamps:
		lamp.light(true)
	await t.frames(2)
	t.check(t._world.gate.open, "gate opens while all four braziers burn")
	t.check(t._world.lit_light_at(brazier.global_position) != null, "lit braziers refill oil")
	await t.build_district(4)
	t.check(t._world.lamps.all(func(lamp: Lamp) -> bool: return lamp.lit) and not t._world.puzzles.braziers_open_gate, "tower braziers still start lit and never open a gate")


static func _test_locks(t: Node) -> void:
	Game.lowered_bridges = {}
	Game.lit_lamps = {}
	await t.build_district(8)
	t.check(t._world.lamps.size() == 4 and t._world.puzzles.bridges.size() == 4, "locks has four lamps and four bridges")
	t.check(t.lamp_for("a") != null and t.lamp_for("a").id == 2 and t.lamp_for("d").id == 3 and t._world.puzzles.bridges["c"].size() == 4 and t._world.puzzles.bridges["d"][0] == Vector2i(10, 12), "lamps map to bridges")
	await _clear_enemies(t)
	t.check(t._world.nav.is_point_solid(Vector2i(9, 4)) and t._world.water.get_cell_tile_data(Vector2i(9, 4)) != null, "bridge a starts as water")
	t.check(not t._world.puzzles.is_safe_cell(Vector2i(9, 4)) and t._world.puzzles.is_safe_cell(Vector2i(5, 5)), "raised bridge is not safe ground")
	t.check(t._world.find_path(Vector2(40, 40), Vector2(200, 40)).size() == 1, "no path across the channel before the bridge")
	t.lamp_for("a").light(true)
	await t.frames(2)
	t.check(not t._world.nav.is_point_solid(Vector2i(9, 4)) and t._world.water.get_cell_tile_data(Vector2i(9, 4)) == null, "lamp 1 lowers bridge a")
	t.check(t._world.ground.get_cell_atlas_coords(Vector2i(9, 4)) == GameTiles.BRIDGE_LR, "bridge a drawn across the channel")
	t.check(Game.lowered_bridges.get(8, []) == ["a"], "lowered bridge saved")
	var path: PackedVector2Array = t._world.find_path(Vector2(40, 40), Vector2(200, 40))
	t.check(path.size() > 1 and not t.path_hits_solid(path), "pathfinding crosses the lowered bridge")
	t.lamp_for("a").snuff()
	await t.frames(2)
	t.check(not t._world.nav.is_point_solid(Vector2i(9, 4)), "bridge stays down when its lamp is snuffed")
	for lamp in t._world.lamps:
		if not lamp.lit and lamp.bridge != "a":
			lamp.light(true)
	await t.frames(2)
	t.check(not t._world.gate.open, "gate needs all four lamps")
	t.lamp_for("a").light(true)
	await t.frames(2)
	t.check(t._world.gate.open, "gate opens with all four lamps")
	t.check(t._world.ground.get_cell_source_id(Vector2i(25, 8)) == GameTiles.SOURCE_TILES and t._world.ground.get_cell_atlas_coords(Vector2i(25, 8)) == GameTiles.BRIDGE_UD, "bridge c drawn along the channel")
	t.check(t._world.ground.get_cell_atlas_coords(Vector2i(10, 12)) == GameTiles.BRIDGE_LR, "bridge d drawn across the lower channel")
	Game.lit_lamps = {8: [0, 1, 3]}
	await t.build_district(8)
	t.check(not t.lamp_for("a").lit and not t._world.nav.is_point_solid(Vector2i(9, 4)), "a lowered bridge survives a reload with its lamp out")
	t.check(not t._world.gate.open, "gate closed again until every lamp is lit")
	Game.lit_lamps = {}
	Game.lowered_bridges = {}


static func _test_toll(t: Node) -> void:
	Game.wave = 0
	var player: Player = await t.build_district(9)
	player.invulnerable = 999.0
	t.check(t._world.waves != null and t._world.puzzles.spawn_points.size() == 4 and t._world.gate == null, "toll runs waves from four spawn points with no gate")
	t.check(t._world.lamps.size() == 4 and t._world.lamps[0].lit and t._world.puzzles.snuffers_hunt_braziers, "toll braziers start lit and snuffers hunt them")
	t.check(t.enemies_of(Enemy).is_empty() and t.enemies_of(WarningPuff).size() == 6 and t._world.waves.state == WaveDirector.State.SPAWNING, "wave 1 starts with six warning puffs")
	await t.frames(75)
	t.check(t.enemies_of(Mote).size() >= 1 and t.enemies_of(Mote).size() < 6, "motes appear after the 1 s warning (%d)" % t.enemies_of(Mote).size())
	await t.frames(200)
	t.check(t.enemies_of(Mote).size() == 6, "wave 1 is six motes")
	player.health = 3
	player.health_changed.emit(player.health, Game.max_health())
	for enemy in t.enemies_of(Enemy):
		enemy.take_damage(99, enemy.global_position + Vector2(8, 0), "pole")
	await t.frames(3)
	t.check(t._world.waves.state == WaveDirector.State.BREAK and Game.wave == 1, "clearing a wave saves the next wave index and starts the break")
	t.check(player.health == 5, "the break heals 2 (%d)" % player.health)
	t._world.waves._timer = 0.05
	await t.frames(80)
	t.check(t.enemies_of(Hound).size() >= 1, "wave 2 brings hounds after the break")
	for enemy in t.enemies_of(Enemy):
		enemy.queue_free()
	await t.frames(2)
	Game.wave = 4
	await t.build_district(9)
	player = Game.player
	player.invulnerable = 999.0
	await t.frames(80)
	var king: ShadowKing = t._world.boss
	t.check(king != null and king is ShadowKing and king.stats.health == 40 and king.stats.rest_time == 1.8, "the Shadow King leads the last wave")
	t.check(king.tint == ShadowKing.TINT and king.sprite.modulate == ShadowKing.TINT, "king tinted dark red")
	t.check(not king._can_be_hurt("pole"), "king cannot be hurt while moving")
	king.bstate = Boss.BState.REST
	t.check(king._can_be_hurt("pole"), "king can be hurt while resting")
	king.bstate = Boss.BState.WAITING
	king.health = 20
	king._finish_move()
	t.check(king._pattern == ShadowKing.ENRAGED_PATTERN and king._pattern[0] == Boss.Move.SLAM and king._pattern[1] == Boss.Move.SLAM and king._pattern[2] == Boss.Move.SLAM, "under 20 health the king slams three times in a row")
	var alpha: Hound = load("res://scenes/enemies/alpha_hound.tscn").instantiate()
	alpha.world = t._world
	alpha.global_position = Vector2(40, 88)
	t._world.add_child(alpha)
	await t.frames(2)
	t.check(alpha.stats.health == 10 and alpha.stats.charges_in_a_row == 2 and alpha.sprite.scale == Vector2(1.5, 1.5) and alpha.sprite.modulate != Color.WHITE, "alpha hound: 10 health, 1.5x size, red tint")
	t.check(alpha.shape.shape.size == Vector2(24, 15), "alpha hound body scaled with it")
	player.global_position = Vector2(120, 88)
	player.invulnerable = 99.0
	alpha.hstate = Hound.HState.WINDUP
	alpha._timer = 0.1
	alpha._charges_left = 1
	var charges := 0
	var tired_seen := false
	var previous := alpha.hstate
	for i in 150:
		await t.frames(1)
		if alpha.hstate == Hound.HState.CHARGE and previous != Hound.HState.CHARGE:
			charges += 1
		if alpha.hstate == Hound.HState.TIRED:
			tired_seen = true
		previous = alpha.hstate
	t.check(charges == 2 and tired_seen and alpha.hstate == Hound.HState.STALK, "alpha hound charges twice in a row before tiring (%d)" % charges)
	player.invulnerable = 0.0
	Game.wave = 0
	await t.teardown_main()


static func _clear_enemies(t: Node) -> void:
	for enemy in t.enemies_of(Enemy):
		enemy.queue_free()
	await t.frames(2)
