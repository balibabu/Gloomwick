class_name EnemyStats
extends Resource

@export var health := 1
@export var damage := 1
@export var speed := 30.0
@export var body_size := Vector2(10, 8)
@export var embers := 2
@export var oil_drop_chance := 0.2
@export var sprite_offset := Vector2(0, -12)
@export var crosses_water := false
@export var touch_damage := true
@export var scale := 1.0
@export var tint := Color.WHITE

@export var charges_in_a_row := 1

@export var aggro_range := 96.0
@export var stalk_distance := 56.0
@export var stalk_min := 1.5
@export var stalk_max := 2.5
@export var windup_time := 0.6
@export var aim_lock_before := 0.2
@export var charge_speed := 200.0
@export var charge_time := 0.45
@export var tired_time := 0.8
@export var dizzy_time := 1.5

@export var chase_extra := 24.0
@export var give_up_extra := 32.0
@export var wobble_speed := 20.0
@export var drift_min := 1.0
@export var drift_max := 2.0

@export var flee_range := 64.0
@export var flee_speed := 45.0
@export var throw_interval := 2.0
@export var throw_windup := 0.4
@export var soot_speed := 90.0
@export var soot_lifetime := 2.0
@export var snuff_time := 3.0
@export var repath_interval := 0.5

@export var slam_radius := 32.0
@export var slam_follow := 0.6
@export var slam_wait := 0.4
@export var ring_speed := 70.0
@export var ring_count := 8
@export var ring_windup := 0.6
@export var ring_gap := 0.5
@export var rest_time := 2.5
@export var chase_time := 4.0
@export var shroud_time := 4.0
@export var max_summons := 4
