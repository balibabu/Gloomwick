extends Node2D

@onready var world: DistrictBuilder = $World
@onready var menus: CanvasLayer = $Menus


func _ready() -> void:
	Game.on_main_ready(self)


func start_district(index: int, lamp_id: int) -> void:
	menus.close_all()
	Game.boss_removed.emit()
	Game.player = world.build(index, lamp_id)
	Game.player_spawned.emit(Game.player)
	if world.boss != null:
		Game.on_boss_health(world.boss.health, world.boss.stats.health)


func show_victory(stats: String) -> void:
	menus.show_victory(stats)
