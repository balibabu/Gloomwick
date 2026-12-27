extends Node

const UI_CHECKS := preload("res://tests/ui_checks.gd")
const ACT2_CHECKS := preload("res://tests/act2_checks.gd")

var checks := 0
var failures := 0
var _root: Node
var _world: DistrictBuilder
var _placeholder: Node


func _ready() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("ok   %s" % label)
	else:
		failures += 1
		printerr("FAIL %s" % label)


func check_near(actual: float, expected: float, tolerance: float, label: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s (%.2f vs %.2f)" % [label, actual, expected])


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func release_all() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "attack", "flare", "dash", "interact"]:
		Input.action_release(action)


func build_district(index: int, lamp_id: int = -1) -> Player:
	if _world != null:
		_root.remove_child(_world)
		_world.queue_free()
		_world = null
	_world = DistrictBuilder.new()
	_root.add_child(_world)
	await get_tree().process_frame
	var player: Player = _world.build(index, lamp_id)
	Game.player = player
	Game.playing = true
	return player


func enemies_of(type: Variant) -> Array:
	var result := []
	for child in _world.get_children():
		if is_instance_of(child, type):
			result.append(child)
	return result


func _run() -> void:
	await get_tree().process_frame
	_placeholder = Node.new()
	get_tree().root.add_child(_placeholder)
	get_tree().current_scene = _placeholder
	_root = Node2D.new()
	get_tree().root.add_child(_root)
	print("Game autoload present: %s" % (Game != null))
	await _test_maps()
	await _test_tileset()
	await _test_district_build()
	await _test_player_movement()
	await _test_lamps_and_gate()
	await _test_combat_and_pickups()
	await _test_motes()
	await _test_hound()
	await _test_snuffer()
	await _test_flare_and_oil()
	await _test_save_data()
	await ACT2_CHECKS.run(self)
	await UI_CHECKS.run(self)
	await _test_full_game()
	print("CHECKS %d FAILURES %d" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _test_maps() -> void:
	print("-- maps")
	var lamp_counts := [1, 3, 3, 3, 0, 2, 3, 0, 4, 0]
	var total_embers := 0
	var ember_value := {"m": 2, "h": 5, "s": 8}
	for i in Districts.MAPS.size():
		var rows := Districts.rows(i)
		var width := rows[0].length()
		var lamps := 0
		var gates := 0
		for row in rows:
			check(row.length() == width, "district %d rectangular" % i)
			for ch in row:
				if Districts.is_lamp_char(ch):
					lamps += 1
				if ch == "G":
					gates += 1
				if ember_value.has(ch):
					total_embers += ember_value[ch]
		check(lamps == lamp_counts[i], "district %d has %d lamps" % [i, lamp_counts[i]])
		if i != 4 and i < Districts.MAPS.size() - 1:
			check(gates == 1, "district %d has a gate" % i)
		else:
			check(gates == 0, "district %d has no gate" % i)
		var size := Districts.size(i)
		check(size.x == Vector2i(width, rows.size()).x, "district %d size" % i)
	check(Districts.NAMES.size() == Districts.MAPS.size() and Districts.NAMES[9] == "The Last Toll", "ten named districts")
	check(Districts.bridge_for_lamp("3") == "c" and Districts.is_bridge_char("d") and not Districts.is_bridge_char("e"), "bridge letters follow lamps")
	check(total_embers == 184, "districts hold 184 embers (%d)" % total_embers)


func _test_tileset() -> void:
	print("-- tileset")
	var tile_set := GameTiles.build_tileset()
	check(tile_set.get_physics_layers_count() == 2, "two physics layers")
	check(tile_set.get_physics_layer_collision_layer(0) == 1, "world layer is 1")
	check(tile_set.get_physics_layer_collision_layer(1) == 2, "water layer is 2")
	var source: TileSetAtlasSource = tile_set.get_source(0)
	for coords in GameTiles.WALLS:
		check(source.get_tile_data(coords, 0).get_collision_polygons_count(0) == 1, "solid tile %s has collision" % coords)
	for coords in GameTiles.WATERS:
		check(source.get_tile_data(coords, 0).get_collision_polygons_count(1) == 1, "water tile %s has water collision" % coords)
	check(source.get_tile_data(GameTiles.GRASS, 0).get_collision_polygons_count(0) == 0, "grass is walkable")


func _test_district_build() -> void:
	print("-- district build")
	var player := await build_district(0)
	check(player != null and player is Player, "player spawned")
	check(player.world == _world, "player bound to world")
	check_near(player.global_position.x, 40.0, 0.01, "player spawn x")
	check_near(player.global_position.y, 136.0, 0.01, "player spawn y")
	check(player.camera.limit_right == 480 and player.camera.limit_bottom == 272, "camera limits match map")
	check(_world.gate != null and not _world.gate.open, "gate starts closed")
	check(_world.gate.rotated, "side gate rotated 90 degrees")
	check(_world.lamps.size() == 1 and _world.lamps[0].id == 0 and not _world.lamps[0].lit, "lamp unlit")
	check(_world.maren != null, "maren placed")
	check(enemies_of(Mote).size() == 2, "two motes in Lantern Square")
	check(_world.ground.get_used_cells().size() > 200, "ground filled")
	check(_world.solid.get_cell_tile_data(Vector2i(0, 0)) != null, "wall tile solid")
	check(_world.ground.get_cell_tile_data(Vector2i(0, 0)) == null, "wall tile not on ground layer")
	check(_world.nav.is_point_solid(Vector2i(0, 0)), "nav marks wall solid")
	check(not _world.nav.is_point_solid(Vector2i(5, 5)), "nav marks grass free")
	check(_world.nav.is_point_solid(Vector2i(2, 1)), "nav marks house solid")
	var path := _world.find_path(player.global_position, _world.lamps[0].global_position)
	check(path.size() > 0, "path to lamp exists")
	check(_world.lamp_in_range(player.global_position, 20.0) == null, "lamp out of range at spawn")
	var gardens := await build_district(2)
	check(_world.solid.get_cell_tile_data(Vector2i(11, 1)) == null, "water is not a y-sorted wall tile")
	check(_world.water.get_cell_tile_data(Vector2i(11, 1)) != null and _world.water.z_index == -1 and not _world.water.y_sort_enabled, "water is drawn flat below everything that floats or stands near it")
	check(_world.water.get_cell_tile_data(Vector2i(11, 1)).get_collision_polygons_count(1) == 1, "water has water collision")
	check(_world.ground.get_cell_tile_data(Vector2i(12, 4)) != null, "bridge is ground")
	check(not _world.nav.is_point_solid(Vector2i(12, 4)), "bridge walkable")
	check(_world.nav.is_point_solid(Vector2i(11, 1)), "water blocks nav")
	check(enemies_of(Hound).size() == 4 and enemies_of(Mote).size() == 6, "gardens enemies")
	check(_world.gate.rotated, "left edge gate rotated")
	check(_world.gate._marker_dir == Vector2.LEFT, "gardens arrow points at the left exit")
	var tower := await build_district(4)
	check(_world.get("boss") != null, "boss placed in tower")
	check(_world.lamps.size() == 4 and _world.lamps[0] is Brazier, "four braziers")
	check(_world.lamps[0].lit, "braziers start lit")
	check(_world.lit_light_at(Vector2(40, 40)) != null, "brazier circle provides light")
	check(_world.nav.is_point_solid(Vector2i(2, 2)), "brazier blocks nav")
	var yard := await build_district(3)
	check(enemies_of(Snuffer).size() == 3, "three snuffers")
	var lamp: Lamp = _world.lamps[0]
	check_near(lamp.global_position.x, 104.0, 0.01, "yard lamp position")
	var around := _world.find_path(Vector2(56, 40), lamp.global_position)
	var all_free := true
	for point in around:
		if _world.nav.is_point_solid(Vector2i((point / 16.0).floor())):
			all_free = false
	check(around.size() >= 6 and all_free, "snuffer path goes around the fence (%d points)" % around.size())


func _test_player_movement() -> void:
	print("-- player movement")
	var player := await build_district(0)
	var start := player.global_position
	Input.action_press("move_right")
	await frames(31)
	release_all()
	check_near(player.global_position.x - start.x, 40.0, 2.0, "walks 80 px/s")
	check_near(player.global_position.y, start.y, 0.01, "no vertical drift")
	check(player.state == Player.State.MOVE, "state MOVE while moving")
	await frames(2)
	check(player.state == Player.State.IDLE, "state IDLE when stopped")
	check(player.sprite.animation == "idle_side" and not player.sprite.flip_h, "idle side animation facing right")
	start = player.global_position
	Input.action_press("move_right")
	Input.action_press("move_down")
	await frames(31)
	release_all()
	var moved := player.global_position.distance_to(start)
	check_near(moved, 40.0, 2.0, "diagonals are not faster")
	player.global_position = Vector2(40, 152)
	Input.action_press("move_left")
	await frames(90)
	release_all()
	check(player.global_position.x >= 21.0, "cannot walk through the wall (x=%.1f)" % player.global_position.x)
	Input.action_press("move_up")
	await frames(120)
	release_all()
	check(player.global_position.y >= 68.0, "cannot walk into the house (y=%.1f)" % player.global_position.y)
	player.global_position = Vector2(100, 100)
	var before := player.global_position
	Input.action_press("move_right")
	Input.action_press("dash")
	await frames(10)
	release_all()
	check(player.global_position.distance_to(before) > 25.0, "dash moves fast")
	check(player.dash_cooldown > 0.0, "dash cooldown started")
	check(player.state == Player.State.DASH or player.state == Player.State.IDLE, "dash state")


func _test_lamps_and_gate() -> void:
	print("-- lamps and gate")
	var player := await build_district(0)
	var lamp := _world.lamps[0]
	check(not Game.is_lamp_lit(0, 0), "lamp not lit in save state")
	player.global_position = lamp.global_position + Vector2(12, 0)
	await frames(1)
	Input.action_press("interact")
	await frames(40)
	check(player.state == Player.State.LIGHTING, "lighting state while holding")
	check(lamp.progress > 0.3 and lamp.progress < 0.8, "progress part way (%.2f)" % lamp.progress)
	check(player.sprite.animation.begins_with("idle"), "player idle while lighting")
	Input.action_release("interact")
	await frames(2)
	check(lamp.progress == 0.0 and player.state != Player.State.LIGHTING, "release resets progress")
	Input.action_press("interact")
	await frames(100)
	Input.action_release("interact")
	await frames(2)
	check(lamp.lit, "lamp lit after 1.5 s hold")
	check(lamp.glow.enabled, "lamp light enabled")
	check_near(lamp.glow.texture_scale, 0.5, 0.001, "lamp light radius 64")
	check(Game.is_lamp_lit(0, 0), "lamp recorded in game state")
	check(_world.gate.open, "gate opened once every lamp lit")
	check(Game.is_gate_open(0), "gate recorded in game state")
	check(_world.gate._glow.visible and _world.gate._marker_dir == Vector2.RIGHT, "open gate glows and its arrow points at the exit")
	var toasts: Array[String] = []
	Game.toast_requested.connect(func(text: String) -> void: toasts.append(text))
	Game.open_gates.erase(0)
	Game.on_gate_opened()
	Game.on_gate_opened()
	check(toasts == ["GATE OPEN!"], "gate announcement shown once (%s)" % str(toasts))
	check(_world.gate.blocker.disabled, "gate blocker disabled")
	check(Game.maren_first_lamp_done, "maren post-lamp flag")
	check(SaveData.has_save(), "save written on lighting")
	check(_world.lit_light_at(lamp.global_position + Vector2(30, 0)) == lamp, "lit circle contains point")
	check(_world.lit_light_at(lamp.global_position + Vector2(70, 0)) == null, "lit circle excludes point")
	player.oil = 20.0
	await frames(31)
	check(player.oil > 24.0, "oil refills 10/s in circle (%.1f)" % player.oil)
	var gate := _world.gate
	await frames(2)
	gate.set_open(false, true)
	await frames(2)
	player.global_position = gate.global_position - Vector2(14, 0)
	Input.action_press("move_right")
	await frames(60)
	release_all()
	check(player.global_position.x < gate.global_position.x - 4.0, "closed gate blocks the player (x=%.1f)" % player.global_position.x)
	await frames(2)
	gate.set_open(true, true)
	var entered := [false]
	gate.entered.connect(func() -> void: entered[0] = true)
	await frames(2)
	player.global_position = gate.global_position - Vector2(14, 0)
	Input.action_press("move_right")
	await frames(40)
	release_all()
	check(entered[0], "open gate triggers the district transition")
	await frames(40)
	check(Game.district_index == 1, "gate loads the next district")


func _test_combat_and_pickups() -> void:
	print("-- combat and pickups")
	var player := await build_district(1)
	for enemy in enemies_of(Enemy):
		enemy.queue_free()
	await frames(2)
	var mote: Mote = load("res://scenes/enemies/mote.tscn").instantiate()
	mote.world = _world
	mote.global_position = player.global_position + Vector2(18, 0)
	_world.add_child(mote)
	await frames(2)
	Game.embers = 0
	player.facing = Vector2.RIGHT
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	check(player.state == Player.State.ATTACK, "attack state")
	await frames(11)
	check(mote.dead, "one swing kills a mote")
	check(mote.flash_timer > 0.0 or mote.dead, "mote flashed white")
	await frames(90)
	var pickups := []
	for child in _world.get_children():
		if child is Pickup:
			pickups.append(child)
	check(pickups.size() + Game.embers >= 2, "mote drops two embers (%d + %d)" % [pickups.size(), Game.embers])
	check(Game.embers == 2, "embers collected (%d)" % Game.embers)
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.world = _world
	hound.global_position = player.global_position + Vector2(-14, 0)
	_world.add_child(hound)
	await frames(2)
	var swings := 0
	while not hound.dead and swings < 6:
		player.facing = Vector2.LEFT
		player.state = Player.State.IDLE
		Input.action_press("attack")
		await frames(1)
		Input.action_release("attack")
		await frames(25)
		swings += 1
	check(hound.dead and swings == 3, "hound dies in exactly three swings (%d)" % swings)
	var flask: Flask = load("res://scenes/pickups/flask.tscn").instantiate()
	flask.global_position = player.global_position
	_world.add_child(flask)
	player.oil = 40.0
	await frames(3)
	check_near(player.oil, 70.0, 0.5, "flask gives 30 oil")
	var heart_pickup: HeartPickup = load("res://scenes/pickups/heart_pickup.tscn").instantiate()
	heart_pickup.global_position = player.global_position
	player.health = 2
	_world.add_child(heart_pickup)
	await frames(3)
	check(player.health == 4, "heart restores 2 health")
	var touch: Mote = load("res://scenes/enemies/mote.tscn").instantiate()
	touch.world = _world
	touch.global_position = player.global_position
	_world.add_child(touch)
	await frames(3)
	check(player.health == 3, "mote touch deals 1 damage")
	check(player.state == Player.State.HURT, "hurt state after touch")
	check(player.invulnerable > 0.9, "one second of safety after a hit")
	player.health = 6
	await frames(80)
	check(player.health == 5, "touching again after invulnerability deals damage again (%d)" % player.health)
	player.invulnerable = 0.0
	player.take_damage(10, player.global_position + Vector2(0, 5))
	check(player.state == Player.State.DEAD, "player dies at zero health")


func _test_motes() -> void:
	print("-- motes")
	var player := await build_district(0)
	for enemy in enemies_of(Enemy):
		enemy.queue_free()
	await frames(2)
	var mote: Mote = load("res://scenes/enemies/mote.tscn").instantiate()
	mote.world = _world
	mote.global_position = player.global_position + Vector2(130, 0)
	_world.add_child(mote)
	await frames(5)
	check(not mote._chasing, "mote drifts beyond light range + 24")
	mote.global_position = player.global_position + Vector2(60, 0)
	await frames(3)
	check(mote._chasing, "mote chases within light range + 24")
	var before := mote.global_position
	await frames(30)
	check(mote.global_position.x < before.x - 5.0, "mote moves toward the player")
	check(absf(mote.global_position.y - before.y) > 1.0, "mote wobbles sideways")
	mote.global_position = player.global_position + Vector2(200, 0)
	await frames(3)
	check(not mote._chasing, "mote gives up 32 px beyond range")
	var lamp := _world.lamps[0]
	lamp.light(true)
	mote.global_position = lamp.global_position + Vector2(30, 0)
	mote._chasing = true
	await frames(3)
	check(mote.global_position.distance_to(lamp.global_position) >= 63.0, "mote pushed out of the lit circle")
	player.global_position = lamp.global_position
	mote.global_position = lamp.global_position + Vector2(lamp.circle_radius + 20.0, 0)
	mote._chasing = true
	var inward_steps := 0
	var settled := false
	for i in 240:
		await get_tree().physics_frame
		var distance := mote.global_position.distance_to(lamp.global_position)
		if distance < 63.0:
			inward_steps += 1
			continue
		if settled and mote.velocity.dot((lamp.global_position - mote.global_position).normalized()) > 0.5:
			inward_steps += 1
		settled = settled or distance < lamp.circle_radius + Mote.LIT_MARGIN
	check(settled and inward_steps == 0, "mote waits at the circle edge instead of vibrating (%d inward frames)" % inward_steps)
	var first: Mote = _world._add_enemy(_world.MOTE_SCENE, Vector2(300, 152))
	var second: Mote = _world._add_enemy(_world.MOTE_SCENE, Vector2(300, 152))
	await frames(40)
	check(first.global_position.distance_to(second.global_position) >= 19.0, "overlapping creatures push each other apart (%.1f px)" % first.global_position.distance_to(second.global_position))
	check(_world.enemies.has(first) and _world.enemies.has(second), "spawned creatures are tracked for separation")


func _test_hound() -> void:
	print("-- hound")
	var player := await build_district(1)
	for enemy in enemies_of(Enemy):
		enemy.queue_free()
	await frames(2)
	player.global_position = Vector2(200, 150)
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.world = _world
	hound.global_position = Vector2(300, 150)
	_world.add_child(hound)
	await frames(2)
	check(hound.hstate == Hound.HState.IDLE, "hound idle beyond 96 px")
	hound.global_position = Vector2(260, 150)
	await frames(2)
	check(hound.hstate == Hound.HState.STALK, "hound stalks within 96 px")
	await frames(150)
	check(hound.hstate != Hound.HState.IDLE, "hound is hunting (%d)" % hound.hstate)
	check(hound.hstate in [Hound.HState.CHARGE, Hound.HState.TIRED, Hound.HState.WINDUP, Hound.HState.STALK, Hound.HState.DIZZY], "hound cycles states")
	check(hound.stats.health == 3 and hound.stats.charge_speed == 200.0, "hound stats from resource")
	for i in 120:
		if hound.hstate != Hound.HState.CHARGE:
			break
		await frames(1)
	hound.take_damage(1, hound.global_position + Vector2(10, 0), "pole")
	check(hound.knock_timer > 0.0, "hound knocked back when not charging")
	hound.global_position = Vector2(200, 100)
	player.global_position = Vector2(200, 25)
	player.invulnerable = 99.0
	hound.hstate = Hound.HState.WINDUP
	hound._timer = 0.7
	await frames(90)
	check(hound.hstate == Hound.HState.DIZZY, "wall makes a charging hound dizzy (%d)" % hound.hstate)
	check(hound._damage_multiplier() == 2.0, "dizzy hound takes double damage")
	player.invulnerable = 0.0


func _test_snuffer() -> void:
	print("-- snuffer")
	var player := await build_district(3)
	for enemy in enemies_of(Enemy):
		enemy.queue_free()
	await frames(2)
	var snuffer: Snuffer = load("res://scenes/enemies/snuffer.tscn").instantiate()
	snuffer.world = _world
	snuffer.global_position = Vector2(56, 40)
	_world.add_child(snuffer)
	player.global_position = Vector2(300, 140)
	await frames(3)
	check(snuffer.sstate == Snuffer.SState.SLEEP, "snuffer sleeps with no lamps lit")
	_world.lamps[0].light(true)
	await frames(3)
	check(snuffer.sstate != Snuffer.SState.SLEEP, "snuffer wakes when a lamp is lit")
	check(snuffer._target_lamp == _world.lamps[0], "snuffer targets the lit lamp")
	await frames(20)
	check(not snuffer._path.is_empty(), "snuffer computed a path")
	var travelled := snuffer.global_position.distance_to(Vector2(56, 40))
	check(travelled > 3.0, "snuffer follows its path")
	snuffer.global_position = _world.lamps[0].global_position + Vector2(8, 0)
	await frames(3)
	check(snuffer.sstate == Snuffer.SState.SNUFFING, "snuffer snuffs when at the lamp")
	check(_world.lamps[0].flickering, "lamp flickers while snuffed")
	snuffer.take_damage(1, snuffer.global_position + Vector2(4, 0), "pole")
	await frames(2)
	check(not _world.lamps[0].flickering and snuffer.sstate != Snuffer.SState.SNUFFING, "damage interrupts snuffing")
	snuffer.knock_timer = 0.0
	snuffer.global_position = _world.lamps[0].global_position + Vector2(8, 0)
	await frames(200)
	check(not _world.lamps[0].lit, "lamp snuffed after 3 s")
	check(not _world.gate.open, "gate did not open")
	player.global_position = snuffer.global_position + Vector2(30, 0)
	await frames(3)
	check(snuffer.sstate == Snuffer.SState.FLEE, "snuffer flees when the player is within 64 px")
	var soot_count := 0
	for i in 300:
		await get_tree().physics_frame
		if is_instance_valid(snuffer):
			player.global_position = snuffer.global_position + Vector2(40, 0)
		for child in _world.get_children():
			if child is SootBall:
				soot_count += 1
				break
		if soot_count > 0:
			break
	check(soot_count > 0, "snuffer throws soot while fleeing")


func _test_flare_and_oil() -> void:
	print("-- flare and oil")
	var player := await build_district(1)
	for enemy in enemies_of(Enemy):
		enemy.queue_free()
	await frames(2)
	player.global_position = Vector2(200, 150)
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.world = _world
	hound.global_position = player.global_position + Vector2(30, 0)
	_world.add_child(hound)
	await frames(2)
	player.oil = 10.0
	player._try_flare()
	check(player.oil == 10.0 and hound.health == 3, "flare fizzles with less than 25 oil")
	player.oil = 100.0
	player._try_flare()
	check_near(player.oil, 75.0, 0.01, "flare costs 25 oil")
	check(player.flare_cooldown > 2.5, "flare cooldown 3 s")
	await frames(3)
	check(hound.health == 1 and hound.stun_timer > 1.0, "flare deals 2 and stuns 1.5 s")
	player.global_position = Vector2(60, 60)
	player.oil = 50.0
	await frames(61)
	check_near(player.oil, 49.0, 0.1, "oil drains 1/s in the dark")
	check(player.light_radius < 24.0 + 72.0 * 0.49 + 4.0, "light radius follows oil")
	player.oil = 0.0
	player.health = 6
	await frames(310)
	check(player.health == 5, "fog bites every 5 s at zero oil (%d)" % player.health)
	Game.upgrades.thick_coat = 1
	Game.upgrades.deep_tank = 2
	Game.upgrades.bright_wick = 1
	Game.upgrades.iron_pole = 1
	player.apply_upgrades()
	check(Game.max_health() == 8 and Game.max_oil() == 150 and Game.pole_damage() == 2 and Game.light_bonus() == 16, "upgrades change stats")
	Game.upgrades = {"deep_tank": 0, "thick_coat": 0, "bright_wick": 0, "iron_pole": 0}
	player.full_restore()


func _test_save_data() -> void:
	print("-- save data")
	Game.embers = 12
	Game.deaths = 3
	Game.play_time = 75.5
	Game.upgrades = {"deep_tank": 1, "thick_coat": 0, "bright_wick": 1, "iron_pole": 0}
	Game.lit_lamps = {0: [0], 1: [1, 2]}
	Game.open_gates = [0]
	Game.respawn_lamp = {0: 0}
	Game.district_index = 1
	Game.save()
	var data = SaveData.load_game()
	check(int(data.embers) == 12 and int(data.deaths) == 3, "save stores embers and deaths")
	check(data.upgrades.deep_tank == 1, "save stores upgrades")
	Game.embers = 0
	Game.upgrades = {"deep_tank": 0, "thick_coat": 0, "bright_wick": 0, "iron_pole": 0}
	var loaded = Game.continue_game()
	await get_tree().process_frame
	check(loaded, "continue loads the save")
	check(Game.embers == 12 and Game.upgrades.deep_tank == 1 and Game.upgrades.bright_wick == 1, "continue restores embers and upgrades")
	check(Game.lit_lamps[1] == [1, 2] and Game.is_lamp_lit(1, 2), "continue restores lit lamps")
	check(Game.is_gate_open(0) and Game.respawn_lamp[0] == 0 and Game.district_index == 1, "continue restores gates and respawn")
	check_near(Game.play_time, 75.5, 0.6, "continue restores play time")
	check(Game.upgrade_cost("deep_tank") == 25 and Game.upgrade_cost("bright_wick") == -1, "upgrade costs track tiers")
	check(Game.upgrade_title("deep_tank") == "Deep Tank II", "upgrade tier titles")
	Game.embers = 10
	check(not Game.buy_upgrade("deep_tank") and Game.embers == 10, "cannot buy without embers")
	Game.embers = 40
	check(Game.buy_upgrade("deep_tank") and Game.embers == 15 and Game.max_oil() == 150, "buying Deep Tank II adds oil")
	check(not Game.buy_upgrade("deep_tank"), "maxed upgrade cannot be bought again")
	SaveData.erase()
	check(not SaveData.has_save(), "save erased")
	Game.upgrades = {"deep_tank": 0, "thick_coat": 0, "bright_wick": 0, "iron_pole": 0}
	Game.embers = 0
	Game.lit_lamps = {}
	Game.open_gates = []
	Game.respawn_lamp = {}
	Game.deaths = 0
	Game.play_time = 0.0
	Game.district_index = 0


func teardown_main() -> void:
	var main: Node = null
	for i in 120:
		main = _find_main()
		if main != null:
			break
		await get_tree().process_frame
	if main != null:
		get_tree().root.remove_child(main)
		main.queue_free()
	get_tree().paused = false
	Game.main = null
	Game.player = null
	Game.playing = false


func lamp_for(letter: String) -> Lamp:
	for lamp in _world.lamps:
		if lamp.bridge == letter:
			return lamp
	return null


func path_hits_solid(path: PackedVector2Array) -> bool:
	for point in path:
		if _world.nav.is_point_solid(Vector2i((point / 16.0).floor())):
			return true
	return false


func _find_main() -> Node:
	for child in get_tree().root.get_children():
		if child.name == "Main" and child.get_node_or_null("World") != null:
			return child
	return null


func _test_full_game() -> void:
	print("-- full game flow")
	_root.remove_child(_world)
	_world.queue_free()
	_world = null
	var main: Node = null
	for i in 120:
		main = _find_main()
		if main != null:
			break
		await get_tree().process_frame
	if main == null:
		main = load("res://scenes/main.tscn").instantiate()
		get_tree().root.add_child(main)
		await get_tree().process_frame
		await get_tree().process_frame
	var mains := 0
	for child in get_tree().root.get_children():
		if child.name == "Main":
			mains += 1
	check(mains == 1 and Game.main == main, "exactly one main scene (%d)" % mains)
	check(Game.main == main and Game.playing, "main registers with game")
	check(Game.player != null and Game.player.state == Player.State.IDLE, "player active in main")
	check(main.get_node("World").lamps.size() == 1, "district built through main")
	check(main.get_node_or_null("HUD") != null and main.get_node_or_null("Menus") != null, "hud and menus present")
	Game.notification(NOTIFICATION_APPLICATION_PAUSED)
	check(get_tree().paused and SaveData.has_save(), "going to the background saves and pauses")
	main.get_node("Menus").close_all()
	var first_player = Game.player
	Game.embers = 9
	Game.deaths = 0
	first_player.take_damage(99, first_player.global_position + Vector2(8, 0))
	await frames(10)
	check(first_player.state == Player.State.DEAD, "player dead")
	for i in 240:
		await get_tree().physics_frame
		if Game.player != first_player and Game.playing:
			break
	check(Game.player != first_player and Game.player != null, "district reloaded with a fresh player")
	check(Game.deaths == 1 and Game.embers == 4, "death halves embers and counts (deaths=%d embers=%d playing=%s)" % [Game.deaths, Game.embers, Game.playing])
	check(Game.player.health == Game.max_health(), "respawn with full health")
	var controls: CanvasLayer = main.get_node("TouchControls")
	var use_button: TouchScreenButton = controls.get_node("Use/Button")
	var flare_button: TouchScreenButton = controls.get_node("Flare/Button")
	var dash_button: TouchScreenButton = controls.get_node("Dash/Button")
	Game.touch_forced = true
	var lamp: Lamp = main.get_node("World").lamps[0]
	check(not use_button.visible, "Use button hidden with nothing in reach")
	Game.player.global_position = lamp.global_position
	await frames(2)
	check(use_button.visible and Game.player.interactable and Game.current_prompt() == "HOLD TO LIGHT", "Use button appears at an unlit lamp with the touch wording (%s)" % Game.current_prompt())
	Game.player.oil = 20.0
	Game.player.oil_changed.emit(Game.player.oil, Game.max_oil())
	check(flare_button.disabled, "Flare is disabled under 25 oil")
	Game.player.oil = 100.0
	Game.player.oil_changed.emit(Game.player.oil, Game.max_oil())
	Game.player.dash_cooldown = 0.5
	await frames(3)
	check(dash_button.disabled and not flare_button.disabled, "Dash is disabled while it cools down")
	Game.player.dash_cooldown = 0.0
	await frames(3)
	check(not dash_button.disabled, "Dash comes back when ready")
	var enemy: Enemy = Game.player.world.enemies[0]
	enemy.global_position = Game.player.global_position + Vector2(24, 0)
	Game.player._set_facing(Vector2.UP)
	Game.player._start_attack()
	check(Game.player.facing == Vector2.RIGHT, "swing turns toward the nearest enemy within 32 px")
	Game.player.state = Player.State.IDLE
	enemy.global_position = Game.player.global_position + Vector2(0, 40)
	Game.player._set_facing(Vector2.LEFT)
	Game.player._start_attack()
	check(Game.player.facing == Vector2.LEFT, "swing keeps its facing when nothing is within 32 px")
	Game.player.state = Player.State.IDLE
	Game.touch_forced = false
	var lamp_x: float = lamp.global_position.x
	Game.player.global_position = lamp.global_position
	Game.rest(lamp)
	check(Game.respawn_lamp.get(0, -1) == 0, "rest sets the respawn lamp")
	check(get_tree().paused, "rest pauses the game")
	get_tree().paused = false
	Game.start_district(4, -1)
	await get_tree().process_frame
	var boss: Boss = Game.player.world.boss
	check(boss != null and boss.touch_hitbox.shove, "tower loads with the boss whose body shoves instead of hurting")
	var start_health: int = Game.player.health
	var boss_cell := Vector2i((boss.global_position / 16.0).floor())
	var approach := Vector2.ZERO
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		var probe: Vector2i = boss_cell + Vector2i(dir * 3.0)
		if not Game.player.world.nav.is_point_solid(probe):
			approach = -dir
			break
	check(approach != Vector2.ZERO, "boss has an open side to approach")
	Game.player.global_position = boss.global_position + approach * 14.0
	await frames(12)
	check(Game.player.health == start_health, "touching the boss costs no health")
	var resting: float = Game.player.global_position.distance_to(boss.global_position)
	check(resting >= 17.0 and resting < 20.0, "the boss body pushes the player to its edge (%.1f px)" % resting)
	SaveData.save_game({"version": 1})
	Game.on_boss_died()
	await frames(175)
	check(Game.district_index == 5 and Game.playing and Game.player != null and Game.player.world.index == 5, "the King's death leads down into the Crumbling Crypt")
	check(not main.get_node("Menus/Victory").visible and SaveData.has_save(), "no victory yet: Act 2 starts with the save kept")
	Game.wave = 4
	Game.start_district(9, -1)
	await frames(80)
	var king: Boss = Game.player.world.boss
	check(king != null and king is ShadowKing, "the Shadow King waits at the end of Act 2")
	Game.on_boss_died()
	await frames(130)
	check(main.get_node("Menus/Victory").visible and get_tree().paused, "victory screen after the Shadow King falls")
	check(not SaveData.has_save(), "victory erases the save")
	main.get_node("Menus").close_all()
	Game.wave = 0
	Game.start_district(0, 0)
	await get_tree().process_frame
	check_near(Game.player.global_position.x, lamp_x, 0.01, "respawn at the lamp after restart")
	get_tree().root.remove_child(main)
	main.queue_free()
	Game.player = null
	Game.main = null
	Game.playing = false
