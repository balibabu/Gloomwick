extends CanvasLayer

var _player: Player

@onready var _stick: Control = $Stick
@onready var _flare: Control = $Flare
@onready var _buttons: Array = [$Attack, $Flare, $Dash, $Use, $Pause]


func _ready() -> void:
	visible = Game.touch_controls_visible()
	Game.player_spawned.connect(_on_player_spawned)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_release_all()
	elif what == NOTIFICATION_UNPAUSED:
		visible = Game.touch_controls_visible()


func _on_player_spawned(player: Player) -> void:
	_unbind_player()
	_player = player
	if _player == null:
		return
	_player.flare_cooldown_changed.connect(_on_flare_cooldown_changed)
	_player.oil_changed.connect(_on_oil_changed)
	_on_flare_cooldown_changed(1.0 - _player.flare_cooldown / Player.FLARE_COOLDOWN)
	_on_oil_changed(_player.oil, Game.max_oil())


func _unbind_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.flare_cooldown_changed.disconnect(_on_flare_cooldown_changed)
		_player.oil_changed.disconnect(_on_oil_changed)
	_player = null


func _release_all() -> void:
	_stick.release()
	for button in _buttons:
		button.release()


func _on_flare_cooldown_changed(ratio: float) -> void:
	_flare.set_cooldown(ratio)


func _on_oil_changed(current: float, _maximum: float) -> void:
	_flare.set_low_oil(current < Player.FLARE_COST)
