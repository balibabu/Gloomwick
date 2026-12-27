class_name WaveDirector
extends Node

enum State { IDLE, SPAWNING, FIGHTING, BREAK }

const SCENES := {
	"mote": preload("res://scenes/enemies/mote.tscn"),
	"hound": preload("res://scenes/enemies/hound.tscn"),
	"snuffer": preload("res://scenes/enemies/snuffer.tscn"),
	"alpha": preload("res://scenes/enemies/alpha_hound.tscn"),
	"king": preload("res://scenes/enemies/shadow_king.tscn"),
}
const WAVES := [
	[{"scene": "mote", "count": 6}],
	[{"scene": "hound", "count": 3}],
	[{"scene": "mote", "count": 4}, {"scene": "snuffer", "count": 2}],
	[{"scene": "alpha", "count": 1}, {"scene": "mote", "count": 2}],
	[{"scene": "king", "count": 1}],
]
const WARN_TIME := 1.0
const STAGGER := 0.3
const BREAK_TIME := 5.0
const BREAK_HEAL := 2

var world: DistrictBuilder
var wave := 0
var state: int = State.IDLE
var _queue: Array[Dictionary] = []
var _alive: Array[Enemy] = []
var _timer := 0.0
var _next_spawn := 0


func start(wave_index: int) -> void:
	wave = clampi(wave_index, 0, WAVES.size() - 1)
	_begin_wave()


func _begin_wave() -> void:
	state = State.SPAWNING
	_queue = []
	_alive = []
	var points := world.puzzles.spawn_points
	var delay := WARN_TIME
	for group: Dictionary in WAVES[wave]:
		for i in int(group.count):
			var cell: Vector2i = points[_next_spawn % points.size()]
			_next_spawn += 1
			_queue.append({"scene": group.scene, "at": Districts.cell_center(cell), "delay": delay})
			delay += STAGGER
	var last := wave == WAVES.size() - 1
	Game.toast_requested.emit("THE SHADOW KING" if last else "WAVE %d" % (wave + 1))
	Game.play_sfx("wave")
	for entry: Dictionary in _queue:
		var puff := WarningPuff.new()
		puff.position = entry.at
		puff.duration = float(entry.delay)
		world.add_child(puff)
	Game.play_sfx("puff", randf_range(0.9, 1.1), -6.0)


func _process(delta: float) -> void:
	match state:
		State.SPAWNING:
			for entry: Dictionary in _queue:
				entry.delay = float(entry.delay) - delta
			while not _queue.is_empty() and float(_queue[0].delay) <= 0.0:
				_spawn(_queue.pop_front())
			if _queue.is_empty():
				state = State.FIGHTING
		State.FIGHTING:
			_prune()
			if _alive.is_empty():
				_wave_cleared()
		State.BREAK:
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave()


func _spawn(entry: Dictionary) -> void:
	var enemy := world.spawn_enemy(SCENES[entry.scene], entry.at)
	if enemy is ShadowKing:
		world.register_boss(enemy)
	enemy.died.connect(func(who: Enemy) -> void: _alive.erase(who))
	_alive.append(enemy)
	Game.play_sfx("summon", 1.0 if entry.scene == "king" else 1.35, -8.0)


func _prune() -> void:
	var alive: Array[Enemy] = []
	for who in _alive:
		if is_instance_valid(who) and not who.dead:
			alive.append(who)
	_alive = alive


func _wave_cleared() -> void:
	if wave >= WAVES.size() - 1:
		state = State.IDLE
		return
	wave += 1
	Game.wave = wave
	Game.save()
	state = State.BREAK
	_timer = BREAK_TIME
	Game.toast_requested.emit("WAVE CLEARED")
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.heal(BREAK_HEAL)
