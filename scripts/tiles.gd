class_name GameTiles
extends RefCounted

const SIZE := 16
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
	var source := TileSetAtlasSource.new()
	source.texture = load("res://art/tiles.png")
	source.texture_region_size = Vector2i(SIZE, SIZE)
	tile_set.add_source(source, 0)
	for y in 2:
		for x in 10:
			if Vector2i(x, y) != Vector2i(9, 1):
				source.create_tile(Vector2i(x, y))
	var square := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for coords in WALLS:
		var data := source.get_tile_data(coords, 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
		data.y_sort_origin = 8
	for coords in WATERS:
		var data := source.get_tile_data(coords, 0)
		data.add_collision_polygon(1)
		data.set_collision_polygon_points(1, 0, square)
		data.y_sort_origin = 8
	return tile_set

static func is_water(coords: Vector2i) -> bool:
	return coords == WATER_A or coords == WATER_B
