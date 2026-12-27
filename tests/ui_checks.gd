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
	var title: Control = load("res://scenes/title.tscn").instantiate()
	t.get_tree().root.add_child(title)
	await t.get_tree().process_frame
	check(t, title.get_node("Buttons/HowTo") is Button, "title offers HOW TO PLAY")
	title.get_node("Buttons/HowTo").pressed.emit()
	check(t, title._how_to.visible, "title button opens how to play")
	title._how_to.close()
	check(t, not title._how_to.visible and title.get_node("Buttons/HowTo").has_focus(), "closing returns focus to the button")
	SaveData.save_game({"version": 1})
	title.get_node("Buttons/NewGame").pressed.emit()
	check(t, title._confirm.visible and not title._busy, "new game asks before erasing a save")
	title._confirm._on_no()
	check(t, not title._confirm.visible and SaveData.has_save() and title.get_node("Buttons/NewGame").has_focus(), "cancel keeps the save")
	title.get_node("Buttons/NewGame").pressed.emit()
	check(t, title._confirm.visible, "new game asks again")
	title._confirm._on_yes()
	check(t, not title._confirm.visible and title._busy and not SaveData.has_save(), "confirming starts over and erases the save")
	t.get_tree().root.remove_child(title)
	title.queue_free()


static func _test_touch_buttons(t: Node) -> void:
	var controls: CanvasLayer = load("res://scenes/ui/touch_controls.tscn").instantiate()
	t.get_tree().root.add_child(controls)
	await t.get_tree().process_frame
	for name in ["Attack", "Flare", "Dash", "Use"]:
		var button: Control = controls.get_node(name)
		check(t, button.icon is Texture2D and button.icon.get_size() == Vector2(16, 16), "%s button shows an icon" % name)
	t.get_tree().root.remove_child(controls)
	controls.queue_free()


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
