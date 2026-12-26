class_name Gate
extends Node2D

signal entered

const TILESET_TEXTURE := preload("res://art/tiles.png")

@export var rotated := false

var district := -1
var open := false
var _closed_texture: AtlasTexture
var _open_texture: AtlasTexture

@onready var sprite: Sprite2D = $Sprite
@onready var blocker: CollisionShape2D = $Blocker/Shape
@onready var zone: Area2D = $Zone


func _ready() -> void:
	_closed_texture = Frames.region(TILESET_TEXTURE, Vector2i(16, 16), GameTiles.GATE_CLOSED.y, GameTiles.GATE_CLOSED.x)
	_open_texture = Frames.region(TILESET_TEXTURE, Vector2i(16, 16), GameTiles.GATE_OPEN.y, GameTiles.GATE_OPEN.x)
	if rotated:
		sprite.rotation = PI / 2.0
	zone.body_entered.connect(_on_body_entered)
	set_open(Game.is_gate_open(district), true)


func set_open(value: bool, silent: bool = false) -> void:
	var was_open := open
	open = value
	sprite.texture = _open_texture if open else _closed_texture
	blocker.set_deferred("disabled", open)
	if open and not was_open and not silent:
		Game.play_sfx("gate")


func _on_body_entered(body: Node2D) -> void:
	if open and body is Player and Game.playing:
		entered.emit()
		Game.on_gate_entered()
