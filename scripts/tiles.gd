class_name GameTiles
extends RefCounted

const SIZE := 16
const SOURCE_TILES := 0
const SOURCE_CRUMBLE := 1
const SOURCE_PLATE := 2
const GRASS := Vector2i(0, 0)
const FLOWER := Vector2i(1, 0)
const COBBLE := Vector2i(2, 0)
const CRACKED_COBBLE := Vector2i(3, 0)
const BRICK := Vector2i(4, 0)
const ROOF := Vector2i(5, 0)
const WINDOW := Vector2i(6, 0)
const DOOR := Vector2i(7, 0)
const WATER_A := Vector2i(8, 0)
const WATER_B := Vector2i(9, 0)
const BRIDGE_LR := Vector2i(0, 1)
const BRIDGE_UD := Vector2i(1, 1)
const TREE := Vector2i(2, 1)
const ROCK := Vector2i(3, 1)
const FENCE := Vector2i(4, 1)
const FLOOR := Vector2i(5, 1)
const CRACKED_FLOOR := Vector2i(6, 1)
const GATE_CLOSED := Vector2i(7, 1)
const GATE_OPEN := Vector2i(8, 1)
const CRUMBLE_SOLID := Vector2i(0, 0)
const CRUMBLE_SHAKING := Vector2i(1, 0)
const CRUMBLE_BROKEN := Vector2i(2, 0)
const PLATE_UP := Vector2i(0, 0)
const PLATE_DOWN := Vector2i(1, 0)

const WALLS: Array[Vector2i] = [BRICK, ROOF, WINDOW, DOOR, TREE, ROCK, FENCE, GATE_CLOSED]
const WATERS: Array[Vector2i] = [WATER_A, WATER_B]

static func build_tileset() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(SIZE, SIZE)
	tile_set.add_physics_layer(0)
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)
	tile_set.add_physics_layer(1)
	tile_set.set_physics_layer_collision_layer(1, 2)
	tile_set.set_physics_layer_collision_mask(1, 0)
	var source := _add_atlas(tile_set, SOURCE_TILES, "res://art/tiles.png", [Vector2i(9, 1)])
	var square := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for coords in WALLS:
		_add_polygon(source, coords, 0, square)
	for coords in WATERS:
		_add_polygon(source, coords, 1, square)
	var crumble := _add_atlas(tile_set, SOURCE_CRUMBLE, "res://art/crumble.png")
	_add_polygon(crumble, CRUMBLE_BROKEN, 1, square)
	_add_atlas(tile_set, SOURCE_PLATE, "res://art/plate.png")
	return tile_set

static func _add_atlas(tile_set: TileSet, id: int, path: String, skip: Array = []) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = load(path)
	source.texture_region_size = Vector2i(SIZE, SIZE)
	tile_set.add_source(source, id)
	var size := source.texture.get_size() / SIZE
	for y in size.y:
		for x in size.x:
			if not skip.has(Vector2i(x, y)):
				source.create_tile(Vector2i(x, y))
	return source

static func _add_polygon(source: TileSetAtlasSource, coords: Vector2i, layer: int, square: PackedVector2Array) -> void:
	var data := source.get_tile_data(coords, 0)
	data.add_collision_polygon(layer)
	data.set_collision_polygon_points(layer, 0, square)
	if layer == 0:
		data.y_sort_origin = 8

static func is_water(coords: Vector2i) -> bool:
	return coords == WATER_A or coords == WATER_B
