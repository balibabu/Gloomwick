extends Node

var out_dir := "docs/screenshots"
var shot_index := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	call_deferred("_run")


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	shot_index += 1
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%02d_%s.png" % [out_dir, shot_index, name])
	print("shot %02d_%s" % [shot_index, name])


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func world() -> DistrictBuilder:
	return Game.main.get_node("World")


func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	SaveData.erase()
	var placeholder := Node.new()
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().process_frame
	await wait(0.8)
	await shot("title")
	var title := get_tree().current_scene
	SaveData.save_game({"version": 1, "district": 3, "lit_lamps": {"0": [0, 1, 2], "1": [0, 1, 2], "2": [0, 1, 2]}, "open_gates": [0, 1], "embers": 14, "deaths": 1, "play_time": 402.0})
	title._refresh_continue()
	await wait(0.2)
	await shot("title_continue")
	title.get_node("Buttons/HowTo").pressed.emit()
	await wait(0.2)
	await shot("how_to_play_title")
	title._how_to.close()
	title.get_node("Buttons/NewGame").pressed.emit()
	await wait(0.2)
	await shot("new_game_warning")
	title._confirm._on_no()
	SaveData.erase()
	Game.new_game()
	await wait(1.5)
	await shot("lantern_square")
	world().maren.talk()
	await wait(0.2)
	await shot("maren_dialogue")
	var player := Game.player
	var lamp: Lamp = world().lamps[0]
	player.global_position = lamp.global_position + Vector2(-12, 2)
	await get_tree().process_frame
	Input.action_press("interact")
	await wait(0.9)
	await shot("lighting_lamp")
	await wait(1.2)
	Input.action_release("interact")
	await wait(0.3)
	await shot("lamp_lit_gate_open")
	player.global_position = world().gate.global_position + Vector2(-44, 20)
	player.camera.reset_smoothing()
	await wait(0.6)
	print("GATE at ", world().gate.global_position, " marker_dir ", world().gate._marker_dir, " player ", player.global_position)
	await shot("gate_open_marker")
	await press("pause")
	await wait(0.2)
	await shot("pause_menu")
	Game.main.menus._on_how_to()
	await wait(0.2)
	await shot("how_to_play_pause")
	Game.main.menus.close_all()
	await wait(0.2)
	Game.rest(lamp)
	await wait(0.2)
	await shot("upgrade_menu")
	Game.embers = 37
	Game.main.menus.close_all()
	await wait(0.2)
	Game.start_district(0, -1)
	await wait(0.6)
	player = Game.player
	player.global_position = Vector2(360, 120)
	await wait(0.45)
	player.facing = Vector2.RIGHT
	Input.action_press("attack")
	await get_tree().process_frame
	Input.action_release("attack")
	await wait(0.1)
	await shot("pole_swing")
	Game.start_district(1, -1)
	await wait(0.6)
	player = Game.player
	player.global_position = Vector2(300, 120)
	await wait(0.3)
	player.oil = 100.0
	player._try_flare()
	await wait(0.15)
	await shot("market_row_flare")
	Game.start_district(2, -1)
	await wait(0.6)
	player = Game.player
	player.global_position = Vector2(160, 60)
	await wait(0.4)
	await shot("drowned_gardens")
	var river: Vector2i = world()._water_cells[0]
	for cell in world()._water_cells:
		if not world().nav.is_point_solid(cell + Vector2i(0, 2)):
			river = cell
			break
	for child in world().get_children():
		if child is Mote:
			child.global_position = Vector2(river * 16 + Vector2i(8, 8))
			child.set_physics_process(false)
			break
	player.global_position = Vector2(river * 16 + Vector2i(8, 40))
	await wait(0.5)
	await shot("drowned_gardens_river")
	Game.start_district(3, -1)
	await wait(0.6)
	player = Game.player
	world().lamps[1].light(true)
	await wait(0.1)
	var snuffer: Snuffer = null
	for child in world().get_children():
		if child is Snuffer and snuffer == null:
			snuffer = child
	player.global_position = snuffer.global_position + Vector2(40, 0)
	await wait(1.0)
	await shot("bell_yard_snuffer")
	Game.start_district(4, -1)
	await wait(0.6)
	player = Game.player
	await shot("bell_tower")
	player.global_position = Vector2(160, 80)
	await wait(0.9)
	await shot("boss_slam_shadow")
	await wait(0.7)
	await shot("boss_landed")
	var boss = world().boss
	boss.health = 10
	await wait(2.0)
	await shot("boss_phase3")
	Game.wave = 0
	Game.start_district(5, -1)
	await wait(0.6)
	player = Game.player
	await shot("crumbling_crypt")
	player.global_position = Districts.cell_center(Vector2i(7, 2))
	await wait(0.2)
	Input.action_press("move_right")
	await wait(0.35)
	Input.action_release("move_right")
	await wait(0.2)
	await shot("crypt_tile_shaking")
	await wait(0.6)
	await shot("crypt_tile_broken")
	Game.start_district(6, -1)
	await wait(0.6)
	player = Game.player
	await shot("sunken_vault")
	var rock: PushableRock = world().puzzles.rocks[0]
	world().puzzles.rock_moved(rock, world().puzzles.plates[0].cell)
	player.global_position = Districts.cell_center(Vector2i(7, 6))
	await wait(2.1)
	await shot("vault_rock_on_plate")
	Game.start_district(7, -1)
	await wait(0.6)
	player = Game.player
	await shot("bell_ringers_cellar")
	await wait(1.9)
	for brazier in world().lamps:
		brazier.light(true)
	player.global_position = Districts.cell_center(Vector2i(9, 9))
	await wait(0.5)
	await shot("cellar_braziers_lit")
	await wait(2.6)
	Game.lowered_bridges = {}
	Game.lit_lamps = {}
	Game.start_district(8, -1)
	await wait(0.6)
	player = Game.player
	await shot("lantern_locks")
	for lock_lamp in world().lamps:
		if lock_lamp.bridge == "a" or lock_lamp.bridge == "d":
			lock_lamp.light(true)
	player.global_position = Districts.cell_center(Vector2i(10, 4))
	await wait(2.1)
	await shot("locks_bridge_lowered")
	Game.wave = 0
	Game.start_district(9, -1)
	await wait(0.45)
	player = Game.player
	await shot("the_last_toll")
	await wait(2.3)
	await shot("toll_wave")
	Game.wave = 4
	Game.start_district(9, -1)
	await wait(2.4)
	player = Game.player
	var king: ShadowKing = world().boss
	king.health = 12
	king._finish_move()
	king._pattern_index = king._pattern.size() - 1
	king._start_move()
	player.global_position = king.global_position + Vector2(0, 36)
	await wait(0.3)
	await shot("shadow_king_enraged")
	Game.main.show_victory("Time 14:02   Deaths 3")
	await wait(0.2)
	await shot("victory")
	Game.wave = 0
	Game.main.menus.close_all()
	Game.start_district(0, -1)
	await wait(0.6)
	player = Game.player
	player.take_damage(99, player.global_position + Vector2(6, 0))
	await wait(0.4)
	await shot("death")
	get_tree().quit(0)
