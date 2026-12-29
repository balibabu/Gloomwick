extends RefCounted

const HOW_TO_SCENE := preload("res://scenes/ui/how_to_play.tscn")


static func run(t: Node) -> void:
	print("-- how to play and touch input")
	check(t, not Input.emulate_mouse_from_touch, "touches never become mouse clicks")
	await _test_bare_touch(t)
	await _test_how_to_play(t)
	await _test_title(t)
	await _test_menus(t)
	await _test_touch_buttons(t)


static func check(t: Node, condition: bool, label: String) -> void:
	t.check(condition, label)


static func _test_bare_touch(t: Node) -> void:
	Input.action_release("attack")
	Input.action_release("flare")
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = Vector2(240, 560)
	press.pressed = true
	Input.parse_input_event(press)
	await t.frames(3)
	check(t, not Input.is_action_pressed("attack") and not Input.is_action_pressed("flare"), "a bare touch never swings or flares")
	var release := press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await t.frames(2)


static func _test_how_to_play(t: Node) -> void:
	var how_to: Control = HOW_TO_SCENE.instantiate()
	t.get_tree().root.add_child(how_to)
	await t.get_tree().process_frame
	check(t, not how_to.visible, "how to play starts hidden")
	check(t, how_to.get_node("Panel/Items/Columns/Controls").get_child_count() == 5, "five control rows")
	check(t, how_to.get_node("Panel/Items/Columns/Rules").get_child_count() == 5, "five rule rows with pictures")
	var closed := [false]
	how_to.closed.connect(func() -> void: closed[0] = true)
	how_to.open()
	check(t, how_to.visible and how_to.get_node("Panel/Items/GotIt").has_focus(), "open shows the panel with GOT IT focused")
	how_to.close()
	check(t, not how_to.visible and closed[0], "close hides the panel and reports back")
	t.get_tree().root.remove_child(how_to)
	how_to.queue_free()


static func _test_title(t: Node) -> void:
	SaveData.erase()
	var title: Control = load("res://scenes/title.tscn").instantiate()
	t.get_tree().root.add_child(title)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var buttons: VBoxContainer = title.get_node("Buttons")
	check(t, buttons.get_child(0).name == "Continue" and buttons.get_child(1).name == "NewGame", "continue sits above new game")
	check(t, not title.get_node("Buttons/Continue").visible and title.get_node("Buttons/NewGame").has_focus(), "no save: continue hidden and new game focused")
	check(t, buttons.get_child(2).name == "HowTo" and buttons.get_child(2) is Button, "title offers HOW TO PLAY")
	check(t, absf(buttons.position.y + buttons.size.y / 2.0 - (title.size.y / 2.0 + 55.0)) < 0.5 and buttons.size.y < 50.0, "three buttons stay centred under the lamp (%s)" % buttons.size)
	title.get_node("Buttons/HowTo").pressed.emit()
	check(t, title._how_to.visible, "title button opens how to play")
	title._how_to.close()
	check(t, not title._how_to.visible and title.get_node("Buttons/HowTo").has_focus(), "closing returns focus to the button")
	SaveData.save_game({"version": 1})
	check(t, not title.has_progress(), "a save without progress does not count as progress")
	SaveData.save_game({"version": 1, "district": 3, "lit_lamps": {"3": [0]}, "open_gates": [], "respawn_lamp": {}, "bridges": {}, "upgrades": {"deep_tank": 0}})
	title._refresh_continue()
	await t.get_tree().process_frame
	check(t, title.has_progress() and title.get_node("Buttons/Continue").visible and title.get_node("Buttons/Continue").has_focus(), "progress shows continue on top and focuses it")
	check(t, absf(buttons.position.y + buttons.size.y / 2.0 - (title.size.y / 2.0 + 55.0)) < 0.5 and buttons.size.y > 50.0, "four buttons stay centred under the lamp (%s)" % buttons.size)
	title.get_node("Buttons/NewGame").pressed.emit()
	check(t, title._confirm.visible and not title._busy, "new game asks before erasing progress")
	title._confirm._on_no()
	check(t, not title._confirm.visible and SaveData.has_save() and title.get_node("Buttons/NewGame").has_focus(), "cancel keeps the save")
	title.get_node("Buttons/NewGame").pressed.emit()
	check(t, title._confirm.visible, "new game asks again")
	title._confirm._on_yes()
	check(t, not title._confirm.visible and title._busy and not SaveData.has_save(), "confirming starts over and erases the save")
	t.get_tree().root.remove_child(title)
	title.queue_free()
	await t.teardown_main()


static func _test_touch_buttons(t: Node) -> void:
	var controls: CanvasLayer = load("res://scenes/ui/touch_controls.tscn").instantiate()
	t.get_tree().root.add_child(controls)
	await t.get_tree().process_frame
	var view: Vector2 = controls.get_viewport().get_visible_rect().size
	var layout := [
		{"node": "Swing", "size": 36, "action": "attack", "centre": Vector2(view.x - 22, view.y - 30)},
		{"node": "Dash", "size": 28, "action": "dash", "centre": Vector2(view.x - 60, view.y - 22)},
		{"node": "Flare", "size": 28, "action": "flare", "centre": Vector2(view.x - 20, view.y - 68)},
		{"node": "Use", "size": 28, "action": "interact", "centre": Vector2(view.x - 56, view.y - 60)},
		{"node": "Pause", "size": 16, "action": "pause", "centre": Vector2(view.x - 14, 12)},
	]
	for entry in layout:
		var button: TouchScreenButton = controls.get_node("%s/Button" % entry.node)
		var art: Vector2 = button.texture_normal.get_size()
		var states_ok := true
		if button is TouchActionButton:
			states_ok = button.texture_pressed != null and button.texture_disabled != null
		check(t, art == Vector2(entry.size, entry.size) and states_ok, "%s button uses the %d px art with its state frames" % [entry.node, entry.size])
		check(t, button.action == entry.action, "%s button is bound to %s" % [entry.node, entry.action])
		check(t, _button_centre(button).distance_to(entry.centre) < 0.5, "%s button sits at its brief position %s" % [entry.node, _button_centre(button)])
	var stick: Control = controls.get_node("Stick")
	var stick_centre: Vector2 = stick.position + stick.size / 2.0
	check(t, stick_centre.distance_to(Vector2(34, view.y - 36)) < 0.5, "joystick base is centred 34 from the left and 36 from the bottom")
	check(t, not controls.get_node("Use/Button").visible, "Use stays hidden with nothing in reach")
	var to_window: Transform2D = controls.get_viewport().get_final_transform()
	check(t, await _tap(t, to_window * _button_centre(controls.get_node("Swing/Button")), "attack"), "tapping Swing presses the attack action")
	controls.get_node("Dash/Button").disabled = true
	check(t, not await _tap(t, to_window * _button_centre(controls.get_node("Dash/Button")), "dash"), "a disabled button ignores touches")
	controls.get_node("Dash/Button").disabled = false
	var origin: Vector2 = to_window * stick_centre
	_touch(t, origin, true)
	await t.frames(2)
	check(t, controls.get_node("Stick").is_active() and Input.get_action_strength("move_right") == 0.0, "touching the stick centre grabs it without moving")
	_drag(t, origin, to_window.basis_xform(Vector2(10, 0)))
	await t.frames(2)
	check(t, absf(Input.get_action_strength("move_right") - 0.6) < 0.05 and Input.get_action_strength("move_left") == 0.0, "a 10 px drag is 60%% strength past the dead zone (%.2f)" % Input.get_action_strength("move_right"))
	_drag(t, origin, to_window.basis_xform(Vector2(3, 0)))
	await t.frames(2)
	check(t, Input.get_action_strength("move_right") == 0.0, "a drag inside the 4 px dead zone does nothing")
	_drag(t, origin, to_window.basis_xform(Vector2(40, -10)))
	await t.frames(2)
	check(t, Input.get_action_strength("move_right") > 0.9 and controls.get_node("Stick").knob_offset().length() <= 14.01, "the knob stops at 14 px and reads as full strength (%.2f, knob %.1f px)" % [Input.get_action_strength("move_right"), controls.get_node("Stick").knob_offset().length()])
	_touch(t, origin, false)
	await t.frames(2)
	check(t, not controls.get_node("Stick").is_active() and Input.get_action_strength("move_right") == 0.0 and controls.get_node("Stick").knob_offset() == Vector2.ZERO, "releasing the stick centres the knob and stops moving")
	t.get_tree().root.remove_child(controls)
	controls.queue_free()


static func _button_centre(button: TouchScreenButton) -> Vector2:
	return button.get_parent().position + button.position + button.texture_normal.get_size() / 2.0


static func _tap(t: Node, window_pos: Vector2, action: String) -> bool:
	_touch(t, window_pos, true)
	await t.frames(3)
	var pressed := Input.is_action_pressed(action)
	_touch(t, window_pos, false)
	await t.frames(2)
	return pressed and not Input.is_action_pressed(action)


static func _touch(t: Node, window_pos: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = window_pos
	touch.pressed = down
	Input.parse_input_event(touch)


static func _drag(t: Node, from: Vector2, by: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = from + by
	drag.relative = by
	Input.parse_input_event(drag)


static func _test_menus(t: Node) -> void:
	var menus: CanvasLayer = load("res://scenes/ui/menus.tscn").instantiate()
	t.get_tree().root.add_child(menus)
	await t.get_tree().process_frame
	check(t, menus.get_node("PauseMenu/Center/Panel/Items/HowTo") is Button, "pause menu offers HOW TO PLAY")
	menus._on_how_to()
	check(t, menus._how_to.visible, "pause menu opens how to play")
	menus._toggle_pause()
	check(t, not menus._how_to.visible and not t.get_tree().paused, "pause while reading closes the page instead of resuming")
	t.get_tree().root.remove_child(menus)
	menus.queue_free()
