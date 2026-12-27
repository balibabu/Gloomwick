extends Node

signal embers_changed(value: int)
signal prompt_changed(text: String)
signal district_entered(index: int)
signal dialogue_requested(text: String)
signal boss_health_changed(current: int, maximum: int)
signal boss_removed
signal upgrades_changed
signal player_spawned(player: Player)
signal rest_menu_requested
signal pause_requested(paused: bool)
signal victory
signal toast_requested(text: String)

const MAIN_SCENE := "res://scenes/main.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const FADE_TIME := 0.35
const SFX_DIR := "res://audio/"
const SETTINGS_PATH := "user://settings.cfg"

const MAREN_LINES: Array[String] = [
	"You're the new lamplighter? You're shorter than the last one.",
	"Hold %s at that lamp. Fog respects nothing but light.",
	"Walk in the dark and your oil burns. Watch the bar.",
]
const MAREN_AFTER_LAMP := "There, the gate's open. Light them all, and don't let anything blow them out."
const VICTORY_TEXT := "The bell under the town goes quiet. Gloomwick sleeps with the lights on."
const DISTRICT_HINTS := {5: "THE FLOOR CRUMBLES", 6: "ROCKS ON PLATES", 7: "LIGHT ALL FOUR FAST", 8: "LAMPS LOWER BRIDGES"}
const HINT_DELAY := 2.6

const UPGRADES := {
	"deep_tank": {"title": "Deep Tank", "costs": [15, 25], "desc": "+25 max oil"},
	"thick_coat": {"title": "Thick Coat", "costs": [20, 35], "desc": "+1 heart"},
	"bright_wick": {"title": "Bright Wick", "costs": [15], "desc": "+16 px light"},
	"iron_pole": {"title": "Iron Pole", "costs": [40], "desc": "Swing deals 2 damage"},
}
const UPGRADE_ORDER: Array[String] = ["deep_tank", "thick_coat", "bright_wick", "iron_pole"]

var district_index := 0
var respawn_lamp: Dictionary = {}
var lit_lamps: Dictionary = {}
var open_gates: Array = []
var embers := 0
var upgrades := {"deep_tank": 0, "thick_coat": 0, "bright_wick": 0, "iron_pole": 0}
var deaths := 0
var play_time := 0.0
var maren_line := 0
var maren_first_lamp_done := false
var wave := 0
var lowered_bridges := {}

var player: Player
var main: Node
var playing := false
var touch_forced := false
var touch_forced_off := false
var volume := 1.0
var _current_prompt := ""
var _fade: ColorRect
var _fade_tween: Tween
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_fade_layer()
	_build_sfx_pool()
	_load_settings()
	for arg in OS.get_cmdline_user_args():
		if arg == "--touch":
			touch_forced = true
		if arg == "--no-touch":
			touch_forced_off = true


func _process(delta: float) -> void:
	if playing and not get_tree().paused:
		play_time += delta


func new_game() -> void:
	district_index = 0
	respawn_lamp = {}
	lit_lamps = {}
	open_gates = []
	embers = 0
	upgrades = {"deep_tank": 0, "thick_coat": 0, "bright_wick": 0, "iron_pole": 0}
	deaths = 0
	play_time = 0.0
	maren_line = 0
	maren_first_lamp_done = false
	wave = 0
	lowered_bridges = {}
	SaveData.erase()
	embers_changed.emit(embers)
	upgrades_changed.emit()
	change_scene(MAIN_SCENE)


func continue_game() -> bool:
	var data := SaveData.load_game()
	if data.is_empty():
		return false
	district_index = clampi(int(data.get("district", 0)), 0, Districts.MAPS.size() - 1)
	respawn_lamp = _int_keys(data.get("respawn_lamp", {}))
	lit_lamps = _int_lists(data.get("lit_lamps", {}))
	open_gates = _ints(data.get("open_gates", []))
	embers = int(data.get("embers", 0))
	upgrades = {
		"deep_tank": int(data.get("upgrades", {}).get("deep_tank", 0)),
		"thick_coat": int(data.get("upgrades", {}).get("thick_coat", 0)),
		"bright_wick": int(data.get("upgrades", {}).get("bright_wick", 0)),
		"iron_pole": int(data.get("upgrades", {}).get("iron_pole", 0)),
	}
	deaths = int(data.get("deaths", 0))
	play_time = float(data.get("play_time", 0.0))
	maren_line = int(data.get("maren_line", 0))
	maren_first_lamp_done = bool(data.get("maren_first_lamp_done", false))
	wave = int(data.get("wave", 0))
	lowered_bridges = _string_lists(data.get("bridges", {}))
	embers_changed.emit(embers)
	upgrades_changed.emit()
	change_scene(MAIN_SCENE)
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and playing and not get_tree().paused:
		save()
		pause_requested.emit(true)


func save() -> void:
	SaveData.save_game(_save_dict())


func _save_dict() -> Dictionary:
	return {
		"version": 1,
		"district": district_index,
		"respawn_lamp": respawn_lamp,
		"lit_lamps": lit_lamps,
		"open_gates": open_gates,
		"embers": embers,
		"upgrades": upgrades,
		"deaths": deaths,
		"play_time": play_time,
		"maren_line": maren_line,
		"maren_first_lamp_done": maren_first_lamp_done,
		"wave": wave,
		"bridges": lowered_bridges,
	}


func max_health() -> int:
	return 6 + 2 * int(upgrades.thick_coat)


func max_oil() -> int:
	return 100 + 25 * int(upgrades.deep_tank)


func light_bonus() -> int:
	return 16 if int(upgrades.bright_wick) > 0 else 0


func pole_damage() -> int:
	return 2 if int(upgrades.iron_pole) > 0 else 1


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_cost(id: String) -> int:
	var costs: Array = UPGRADES[id].costs
	if upgrade_level(id) >= costs.size():
		return -1
	return int(costs[upgrade_level(id)])


func upgrade_title(id: String) -> String:
	var level := upgrade_level(id)
	var costs: Array = UPGRADES[id].costs
	var title: String = UPGRADES[id].title
	if costs.size() > 1:
		return "%s %s" % [title, ["I", "II", "III"][level]]
	return title


func upgrade_desc(id: String) -> String:
	return UPGRADES[id].desc


func can_buy(id: String) -> bool:
	var cost := upgrade_cost(id)
	return cost >= 0 and embers >= cost


func buy_upgrade(id: String) -> bool:
	if not can_buy(id):
		return false
	embers -= upgrade_cost(id)
	upgrades[id] = upgrade_level(id) + 1
	embers_changed.emit(embers)
	upgrades_changed.emit()
	if player != null:
		player.apply_upgrades()
	save()
	play_sfx("buy")
	return true


func add_embers(amount: int) -> void:
	embers += amount
	embers_changed.emit(embers)


func change_scene(path: String) -> void:
	playing = false
	player = null
	main = null
	_current_prompt = ""
	await fade_out(FADE_TIME)
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	fade_in(FADE_TIME)


func on_main_ready(main_node: Node) -> void:
	main = main_node
	start_district(district_index, int(respawn_lamp.get(district_index, -1)))


func start_district(index: int, lamp_id: int) -> void:
	district_index = index
	playing = true
	if main != null:
		main.start_district(index, lamp_id)
	district_entered.emit(index)
	_show_hint(index)
	save()


func _show_hint(index: int) -> void:
	if not DISTRICT_HINTS.has(index):
		return
	await get_tree().create_timer(HINT_DELAY).timeout
	if playing and district_index == index and not get_tree().paused:
		toast_requested.emit(DISTRICT_HINTS[index])


func on_gate_entered() -> void:
	if district_index >= Districts.MAPS.size() - 1:
		return
	playing = false
	var next := district_index + 1
	await fade_out(FADE_TIME)
	start_district(next, int(respawn_lamp.get(next, -1)))
	fade_in(FADE_TIME)


func handle_death() -> void:
	deaths += 1
	embers = embers / 2
	embers_changed.emit(embers)
	playing = false
	save()
	await fade_out(FADE_TIME)
	start_district(district_index, int(respawn_lamp.get(district_index, -1)))
	fade_in(FADE_TIME)


func restart_at_lamp() -> void:
	playing = false
	get_tree().paused = false
	await fade_out(FADE_TIME)
	start_district(district_index, int(respawn_lamp.get(district_index, -1)))
	fade_in(FADE_TIME)


func to_title() -> void:
	get_tree().paused = false
	SaveData.save_game(_save_dict())
	change_scene(TITLE_SCENE)


func on_lamp_lit(lamp: Lamp) -> void:
	var list: Array = lit_lamps.get(district_index, [])
	if not list.has(lamp.id):
		list.append(lamp.id)
	lit_lamps[district_index] = list
	if district_index == 0 and not maren_first_lamp_done:
		maren_first_lamp_done = true
		say(MAREN_AFTER_LAMP)
	save()


func on_lamp_snuffed(lamp: Lamp) -> void:
	var list: Array = lit_lamps.get(district_index, [])
	list.erase(lamp.id)
	lit_lamps[district_index] = list


func is_lamp_lit(district: int, id: int) -> bool:
	var list: Array = lit_lamps.get(district, [])
	return list.has(id)


func is_gate_open(district: int) -> bool:
	return open_gates.has(district)


func on_gate_opened() -> void:
	if open_gates.has(district_index):
		return
	open_gates.append(district_index)
	save()
	toast_requested.emit("GATE OPEN!")


func rest(lamp: Lamp) -> void:
	respawn_lamp[district_index] = lamp.id
	player.full_restore()
	save()
	pause_requested.emit(true)
	rest_menu_requested.emit()


func on_boss_health(current: int, maximum: int) -> void:
	boss_health_changed.emit(current, maximum)


func on_boss_died() -> void:
	boss_removed.emit()
	play_sfx("bell")
	if district_index < Districts.MAPS.size() - 1:
		await get_tree().create_timer(2.0).timeout
		if not playing:
			return
		var next := district_index + 1
		playing = false
		await fade_out(FADE_TIME)
		start_district(next, int(respawn_lamp.get(next, -1)))
		fade_in(FADE_TIME)
		return
	victory.emit()
	await get_tree().create_timer(2.0).timeout
	on_victory_screen()


func on_bridge_lowered(district: int, letter: String) -> void:
	var list: Array = lowered_bridges.get(district, [])
	if list.has(letter):
		return
	list.append(letter)
	lowered_bridges[district] = list
	save()


func on_victory_screen() -> void:
	playing = false
	SaveData.erase()
	var stats := "Time %s   Deaths %d" % [format_time(play_time), deaths]
	if main != null:
		main.show_victory(stats)


func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]


func next_maren_line() -> String:
	var line: String = MAREN_LINES[maren_line % MAREN_LINES.size()]
	maren_line += 1
	if line.contains("%s"):
		return line % interact_name()
	return line


func say(text: String) -> void:
	dialogue_requested.emit(text)


func show_prompt(text: String) -> void:
	if text == _current_prompt:
		return
	_current_prompt = text
	prompt_changed.emit(text)


func interact_name() -> String:
	return "USE" if touch_controls_visible() else "E"


func current_prompt() -> String:
	return _current_prompt


func prompt_text(touch_text: String, key_text: String) -> String:
	return touch_text if touch_controls_visible() else key_text


func touch_controls_visible() -> bool:
	if touch_forced_off:
		return false
	return touch_forced or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	_save_settings()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		volume = clampf(float(config.get_value("audio", "volume", 1.0)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", volume)
	config.save(SETTINGS_PATH)


func fade_out(duration: float = FADE_TIME) -> void:
	await _fade_to(1.0, duration)


func fade_in(duration: float = FADE_TIME) -> void:
	_fade_to(0.0, duration)


func _fade_to(target: float, duration: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(_fade, "color:a", target, duration)
	await _fade_tween.finished


func _build_fade_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.name = "FadeLayer"
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


func _build_sfx_pool() -> void:
	for i in 10:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Master"
		add_child(voice)
		_sfx_pool.append(voice)


func play_sfx(sfx_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx_streams.get(sfx_name)
	if stream == null:
		var path := SFX_DIR + sfx_name + ".wav"
		if not ResourceLoader.exists(path):
			return
		stream = load(path)
		_sfx_streams[sfx_name] = stream
	var voice: AudioStreamPlayer = _sfx_pool[0]
	for candidate in _sfx_pool:
		if not candidate.playing:
			voice = candidate
			break
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()


func _int_keys(data: Variant) -> Dictionary:
	var result := {}
	if data is Dictionary:
		for key in data:
			result[int(key)] = int(data[key])
	return result


func _int_lists(data: Variant) -> Dictionary:
	var result := {}
	if data is Dictionary:
		for key in data:
			result[int(key)] = _ints(data[key])
	return result


func _ints(data: Variant) -> Array:
	var result := []
	if data is Array:
		for value in data:
			result.append(int(value))
	return result


func _string_lists(data: Variant) -> Dictionary:
	var result := {}
	if data is Dictionary:
		for key in data:
			var letters := []
			for value in data[key]:
				letters.append(str(value))
			result[int(key)] = letters
	return result
