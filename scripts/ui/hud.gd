extends CanvasLayer

const HEARTS_TEXTURE := preload("res://art/hearts.png")
const HEART_SIZE := 16
const HEART_FULL := 0
const HEART_HALF := 1
const HEART_EMPTY := 2
const DISTRICT_HOLD := 1.4
const DISTRICT_FADE := 0.6
const TOAST_HOLD := 2.0
const TOAST_FADE := 0.5

var _player: Player
var _heart_textures: Array[Texture2D] = []
var _hearts: Array[TextureRect] = []
var _prompt_text := ""
var _district_tween: Tween

@onready var _hearts_box: Control = $Root/Hearts
@onready var _oil_bar: TextureProgressBar = $Root/OilBar
@onready var _embers_box: Control = $Root/Embers
@onready var _embers_label: Label = $Root/Embers/Count
@onready var _boss_box: Control = $Root/Boss
@onready var _boss_bar: ProgressBar = $Root/Boss/Bar
@onready var _district_label: Label = $Root/District
@onready var _dialogue: PanelContainer = $Root/Dialogue
@onready var _dialogue_label: Label = $Root/Dialogue/Text
@onready var _prompt_label: Label = $Root/Prompt
@onready var _dialogue_timer: Timer = $DialogueTimer
var _toast: Label
var _toast_tween: Tween


func _ready() -> void:
	for col in [HEART_FULL, HEART_HALF, HEART_EMPTY]:
		_heart_textures.append(Frames.region(HEARTS_TEXTURE, Vector2i(HEART_SIZE, HEART_SIZE), 0, col))
	if not Game.touch_controls_visible():
		_embers_box.position.x += 20.0
	else:
		_dialogue.offset_top = -8.0
		_dialogue.offset_right = 76.0
		_dialogue.offset_bottom = 28.0
	Game.embers_changed.connect(_on_embers_changed)
	Game.prompt_changed.connect(_on_prompt_changed)
	Game.district_entered.connect(_on_district_entered)
	Game.dialogue_requested.connect(_on_dialogue_requested)
	Game.boss_health_changed.connect(_on_boss_health_changed)
	Game.boss_removed.connect(_on_boss_removed)
	Game.upgrades_changed.connect(_on_upgrades_changed)
	Game.player_spawned.connect(_on_player_spawned)
	Game.toast_requested.connect(_on_toast)
	_dialogue_timer.timeout.connect(_on_dialogue_timeout)
	_build_toast()
	_on_embers_changed(Game.embers)


func _on_player_spawned(player: Player) -> void:
	_unbind_player()
	_player = player
	if _player == null:
		return
	_player.health_changed.connect(_on_health_changed)
	_player.oil_changed.connect(_on_oil_changed)
	_on_health_changed(_player.health, Game.max_health())
	_on_oil_changed(_player.oil, Game.max_oil())


func _unbind_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.health_changed.disconnect(_on_health_changed)
		_player.oil_changed.disconnect(_on_oil_changed)
	_player = null


func _on_health_changed(current: int, maximum: int) -> void:
	var count := maxi(maximum / 2, 1)
	while _hearts.size() < count:
		var heart := TextureRect.new()
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart.position = Vector2(_hearts.size() * HEART_SIZE, 0)
		_hearts_box.add_child(heart)
		_hearts.append(heart)
	for i in _hearts.size():
		var heart: TextureRect = _hearts[i]
		heart.visible = i < count
		if heart.visible:
			var points := current - i * 2
			var index := HEART_EMPTY if points <= 0 else (HEART_HALF if points == 1 else HEART_FULL)
			heart.texture = _heart_textures[index]


func _on_oil_changed(current: float, maximum: float) -> void:
	_oil_bar.max_value = maximum
	_oil_bar.value = current


func _on_upgrades_changed() -> void:
	_oil_bar.max_value = Game.max_oil()


func _on_embers_changed(value: int) -> void:
	_embers_label.text = str(value)


func _on_prompt_changed(text: String) -> void:
	_prompt_text = text
	_refresh_prompt()


func _refresh_prompt() -> void:
	_prompt_label.text = _prompt_text
	_prompt_label.visible = _prompt_text != "" and not _dialogue.visible


func _on_dialogue_requested(text: String) -> void:
	_dialogue_label.text = text
	_dialogue.visible = true
	_refresh_prompt()
	_dialogue_timer.start()


func _on_dialogue_timeout() -> void:
	_dialogue.visible = false
	_refresh_prompt()


func _build_toast() -> void:
	_toast = Label.new()
	_toast.name = "Toast"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Color(0.95, 0.76, 0.31))
	_toast.add_theme_font_size_override("font_size", 16)
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 26.0
	_toast.offset_bottom = 46.0
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(_toast)


func _on_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_interval(TOAST_HOLD)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, TOAST_FADE)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


func _on_district_entered(index: int) -> void:
	_dialogue_timer.stop()
	_dialogue.visible = false
	_refresh_prompt()
	_district_label.text = Districts.NAMES[clampi(index, 0, Districts.NAMES.size() - 1)].to_upper()
	if _district_tween != null and _district_tween.is_valid():
		_district_tween.kill()
	_district_label.modulate.a = 1.0
	_district_label.visible = true
	_district_tween = create_tween()
	_district_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_district_tween.tween_interval(DISTRICT_HOLD)
	_district_tween.tween_property(_district_label, "modulate:a", 0.0, DISTRICT_FADE)
	_district_tween.tween_callback(_hide_district)


func _hide_district() -> void:
	_district_label.visible = false


func _on_boss_health_changed(current: int, maximum: int) -> void:
	_boss_box.visible = true
	_boss_bar.max_value = maximum
	_boss_bar.value = current


func _on_boss_removed() -> void:
	_boss_box.visible = false
