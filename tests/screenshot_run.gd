extends SceneTree

var out_dir := "docs/screenshots"
var shot_index := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		if arg == "--touch":
			Game.touch_forced = true
	call_deferred("_run")


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	shot_index += 1
	var image := root.get_texture().get_image()
	image.save_png("%s/%02d_%s.png" % [out_dir, shot_index, name])
	print("shot %02d_%s" % [shot_index, name])


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func world() -> DistrictBuilder:
	return Game.main.get_node("World")


func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	await wait(0.6)
	await shot("title")
	Game.new_game()
	await wait(1.2)
	await shot("lantern_square")
	world().maren.talk()
	await wait(0.2)
	await shot("maren_dialogue")
	var player := Game.player
	var lamp: Lamp = world().lamps[0]
	player.global_position = lamp.global_position + Vector2(-12, 2)
	await process_frame
	Input.action_press("interact")
	await wait(0.9)
	await shot("lighting_lamp")
	await wait(1.2)
	Input.action_release("interact")
	await wait(0.3)
	await shot("lamp_lit_gate_open")
	await press("pause")
	await wait(0.2)
	await shot("pause_menu")
	Game.main.menus.close_all()
	await wait(0.2)
	Game.rest(lamp)
	await wait(0.2)
	await shot("upgrade_menu")
	Game.embers = 37
	Game.main.menus.close_all()
	await wait(0.2)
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
	await wait(1.6)
	await shot("boss_slam")
	var boss = world().boss
	boss.health = 10
	await wait(2.0)
	await shot("boss_phase3")
	Game.main.show_victory("Time 12:34   Deaths 2")
	await wait(0.2)
	await shot("victory")
	Game.main.menus.close_all()
	Game.start_district(0, -1)
	await wait(0.6)
	player = Game.player
	player.take_damage(99, player.global_position + Vector2(6, 0))
	await wait(0.4)
	await shot("death")
	quit(0)
