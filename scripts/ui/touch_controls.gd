extends CanvasLayer

var _player: Player
var _low_oil := false

@onready var _stick: Control = $Stick
@onready var _swing: TouchActionButton = $Swing/Button
@onready var _dash: TouchActionButton = $Dash/Button
@onready var _flare: TouchActionButton = $Flare/Button
@onready var _use: TouchActionButton = $Use/Button
@onready var _pause: TouchScreenButton = $Pause/Button


func _ready() -> void:
	visible = Game.touch_controls_visible()
	_use.visible = false
	Game.player_spawned.connect(_on_player_spawned)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_stick.release()
	elif what == NOTIFICATION_UNPAUSED:
		visible = Game.touch_controls_visible()


func _on_player_spawned(player: Player) -> void:
	_unbind_player()
	_player = player
	_use.visible = false
	if _player == null:
		return
	_player.cooldowns_changed.connect(_refresh_actions)
	_player.oil_changed.connect(_on_oil_changed)
	_player.interactable_changed.connect(_on_interactable_changed)
	_on_oil_changed(_player.oil, Game.max_oil())
	_on_interactable_changed(_player.interactable)
	_refresh_actions()


func _unbind_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.cooldowns_changed.disconnect(_refresh_actions)
		_player.oil_changed.disconnect(_on_oil_changed)
		_player.interactable_changed.disconnect(_on_interactable_changed)
	_player = null


func _on_oil_changed(current: float, _maximum: float) -> void:
	_low_oil = current < Player.FLARE_COST
	_refresh_actions()


func _on_interactable_changed(available: bool) -> void:
	_use.visible = available


func _refresh_actions() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_dash.disabled = _player.dash_cooldown > 0.0
	_flare.disabled = _player.flare_cooldown > 0.0 or _low_oil
