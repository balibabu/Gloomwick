extends CanvasLayer

const GOLD := Color(0.94902, 0.756863, 0.305882)
const HOW_TO_SCENE := preload("res://scenes/ui/how_to_play.tscn")
const MUTED := Color(0.62, 0.62, 0.72)
const MAX_GREEN := Color(0.55, 0.85, 0.55)

var _rows: Array[Dictionary] = []
var _pause_seen := -1
var _how_to: Control

@onready var _pause_menu: Control = $PauseMenu
@onready var _upgrade_menu: Control = $UpgradeMenu
@onready var _victory: Control = $Victory
@onready var _resume: Button = $PauseMenu/Center/Panel/Items/Resume
@onready var _restart: Button = $PauseMenu/Center/Panel/Items/Restart
@onready var _how_to_button: Button = $PauseMenu/Center/Panel/Items/HowTo
@onready var _slider: HSlider = $PauseMenu/Center/Panel/Items/VolumeRow/Slider
@onready var _quit: Button = $PauseMenu/Center/Panel/Items/Quit
@onready var _embers_label: Label = $UpgradeMenu/Panel/Items/Header/Embers
@onready var _rows_box: VBoxContainer = $UpgradeMenu/Panel/Items/Rows
@onready var _leave: Button = $UpgradeMenu/Panel/Items/LeaveRow/Leave
@onready var _victory_text: Label = $Victory/Center/Panel/Items/Text
@onready var _victory_stats: Label = $Victory/Center/Panel/Items/Stats
@onready var _again: Button = $Victory/Center/Panel/Items/Again


func _ready() -> void:
	_resume.pressed.connect(_on_resume)
	_restart.pressed.connect(_on_restart)
	_how_to_button.pressed.connect(_on_how_to)
	_quit.pressed.connect(_on_quit)
	_slider.value = Game.volume * 100.0
	_slider.value_changed.connect(_on_volume_changed)
	_leave.pressed.connect(_on_leave)
	_again.pressed.connect(_on_play_again)
	Game.rest_menu_requested.connect(_on_rest_menu_requested)
	Game.pause_requested.connect(_on_pause_requested)
	Game.embers_changed.connect(_on_embers_changed)
	Game.upgrades_changed.connect(_refresh_upgrades)
	_on_embers_changed(Game.embers)
	_build_rows()
	_refresh_upgrades()
	_how_to = HOW_TO_SCENE.instantiate()
	add_child(_how_to)
	_how_to.closed.connect(_resume.grab_focus)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause") and _pause_seen != Engine.get_process_frames():
		_toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	var back: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_BACK
	if back or event.is_action_pressed("pause"):
		_pause_seen = Engine.get_process_frames()
		_toggle_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_toggle_pause()


func close_all() -> void:
	if _how_to != null:
		_how_to.visible = false
	_pause_menu.visible = false
	_upgrade_menu.visible = false
	_victory.visible = false
	get_tree().paused = false


func show_victory(stats: String) -> void:
	_victory_text.text = Game.VICTORY_TEXT
	_victory_stats.text = stats
	_show_only(_victory)
	get_tree().paused = true
	_again.grab_focus()


func _toggle_pause() -> void:
	if _how_to != null and _how_to.visible:
		_how_to.close()
		return
	if not Game.playing or _upgrade_menu.visible or _victory.visible:
		return
	if get_tree().paused:
		close_all()
		return
	_show_only(_pause_menu)
	get_tree().paused = true
	_resume.grab_focus()


func _show_only(panel: Control) -> void:
	for other in [_pause_menu, _upgrade_menu, _victory]:
		other.visible = other == panel


func _on_resume() -> void:
	Game.play_sfx("menu_select")
	close_all()


func _on_restart() -> void:
	Game.play_sfx("menu_select")
	close_all()
	Game.restart_at_lamp()


func _on_how_to() -> void:
	Game.play_sfx("menu_select")
	_how_to.open()


func _on_quit() -> void:
	Game.play_sfx("menu_select")
	close_all()
	Game.to_title()


func _on_play_again() -> void:
	Game.play_sfx("menu_select")
	close_all()
	Game.new_game()


func _on_leave() -> void:
	Game.play_sfx("menu_select")
	close_all()


func _on_volume_changed(value: float) -> void:
	Game.set_volume(value / 100.0)


func _on_pause_requested(paused: bool) -> void:
	if paused:
		get_tree().paused = true
	elif not _upgrade_menu.visible and not _victory.visible:
		close_all()


func _on_rest_menu_requested() -> void:
	get_tree().paused = true
	_show_only(_upgrade_menu)
	_on_embers_changed(Game.embers)
	_refresh_upgrades()
	_focus_buy_or_leave()


func _on_embers_changed(value: int) -> void:
	_embers_label.text = "EMBERS %d" % value
	_refresh_upgrades()


func _build_rows() -> void:
	for id in Game.UPGRADE_ORDER:
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 2)
		var title := Label.new()
		title.add_theme_color_override("font_color", GOLD)
		var desc := Label.new()
		desc.add_theme_color_override("font_color", MUTED)
		text.add_child(title)
		text.add_child(desc)
		var cost := Label.new()
		cost.custom_minimum_size = Vector2(60, 0)
		cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var buy := Button.new()
		buy.text = "BUY"
		buy.custom_minimum_size = Vector2(44, 16)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.pressed.connect(_on_buy.bind(id))
		row.add_child(text)
		row.add_child(cost)
		row.add_child(buy)
		_rows_box.add_child(row)
		_rows.append({"id": id, "title": title, "desc": desc, "cost": cost, "buy": buy})


func _on_buy(id: String) -> void:
	Game.buy_upgrade(id)
	_refresh_upgrades()


func _refresh_upgrades() -> void:
	for row in _rows:
		var id: String = row.id
		var cost := Game.upgrade_cost(id)
		row.title.text = Game.upgrade_title(id).to_upper()
		row.desc.text = Game.upgrade_desc(id)
		row.buy.disabled = not Game.can_buy(id)
		if cost < 0:
			row.cost.text = "MAX"
			row.cost.add_theme_color_override("font_color", MAX_GREEN)
		else:
			row.cost.text = "COST %d" % cost
			row.cost.add_theme_color_override("font_color", GOLD if Game.embers >= cost else MUTED)
	if _upgrade_menu.visible and get_viewport().gui_get_focus_owner() == null:
		_focus_buy_or_leave()


func _focus_buy_or_leave() -> void:
	for row in _rows:
		if not row.buy.disabled:
			row.buy.grab_focus()
			return
	_leave.grab_focus()
