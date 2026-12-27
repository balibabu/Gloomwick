class_name Gate
extends Node2D

signal entered

const TILESET_TEXTURE := preload("res://art/tiles.png")
const LIGHT_TEXTURE := preload("res://art/light.png")
const GOLD := Color(0.95, 0.76, 0.31)
const SHADOW := Color(0, 0, 0, 0.6)
const MARKER_DISTANCE := 14.0
const BOUNCE_SPEED := 5.0
const BOUNCE_HEIGHT := 2.0

@export var rotated := false

var district := -1
var open := false
var _closed_texture: AtlasTexture
var _open_texture: AtlasTexture
var _time := 0.0
var _marker_dir := Vector2.RIGHT
var _glow: Sprite2D

@onready var sprite: Sprite2D = $Sprite
@onready var blocker: CollisionShape2D = $Blocker/Shape
@onready var zone: Area2D = $Zone


func _ready() -> void:
	_closed_texture = Frames.region(TILESET_TEXTURE, Vector2i(16, 16), GameTiles.GATE_CLOSED.y, GameTiles.GATE_CLOSED.x)
	_open_texture = Frames.region(TILESET_TEXTURE, Vector2i(16, 16), GameTiles.GATE_OPEN.y, GameTiles.GATE_OPEN.x)
	if rotated:
		sprite.rotation = PI / 2.0
	_marker_dir = -_inside_direction()
	_build_glow()
	zone.body_entered.connect(_on_body_entered)
	set_open(Game.is_gate_open(district), true)


func _process(delta: float) -> void:
	if not open:
		return
	_time += delta
	_glow.modulate.a = 0.3 + 0.1 * sin(_time * 3.0)
	queue_redraw()


func _draw() -> void:
	if not open:
		return
	var anchor := -_marker_dir * (MARKER_DISTANCE + sin(_time * BOUNCE_SPEED) * BOUNCE_HEIGHT)
	_draw_chevron(anchor, SHADOW, Vector2(1, 1))
	_draw_chevron(anchor, GOLD, Vector2.ZERO)


func set_open(value: bool, silent: bool = false) -> void:
	var was_open := open
	open = value
	sprite.texture = _open_texture if open else _closed_texture
	blocker.set_deferred("disabled", open)
	_glow.visible = open
	queue_redraw()
	if open and not was_open and not silent:
		Game.play_sfx("gate")


func _on_body_entered(body: Node2D) -> void:
	if open and body is Player and Game.playing:
		entered.emit()
		Game.on_gate_entered()


func _build_glow() -> void:
	_glow = Sprite2D.new()
	_glow.texture = LIGHT_TEXTURE
	_glow.scale = Vector2(0.12, 0.12)
	_glow.modulate = Color(GOLD, 0.3)
	_glow.z_index = 1
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = material
	add_child(_glow)


func _draw_chevron(center: Vector2, color: Color, offset: Vector2) -> void:
	var side := _marker_dir.orthogonal()
	var tip := center + _marker_dir * 2.0 + offset
	var back := center - _marker_dir * 3.0 + offset
	draw_line(back + side * 5.0, tip, color, 2.0)
	draw_line(back - side * 5.0, tip, color, 2.0)


func _inside_direction() -> Vector2:
	if district < 0:
		return Vector2.LEFT
	var size := Districts.size(district)
	var cell := Vector2i((global_position / float(Districts.TILE)).floor())
	if cell.x <= 1:
		return Vector2.RIGHT
	if cell.x >= size.x - 3:
		return Vector2.LEFT
	if cell.y <= 1:
		return Vector2.DOWN
	return Vector2.UP
