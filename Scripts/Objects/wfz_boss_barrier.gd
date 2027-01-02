class_name WFZBoss_Barrier
extends StaticBody2D

@export var active_at_start: bool = false

var active: bool
var run_time: float = 0.0

@onready var beam: ColorRect = $LaserBeam

func _ready() -> void:
	active = active_at_start
	set_collision_layer_value(1,active)
	set_collision_layer_value(2,active)
	set_collision_layer_value(3,active)


func _process(delta: float) -> void:
	if active:
		beam.color.a = move_toward(beam.color.a,0.75,delta)
		run_time += delta
	else:
		beam.color.a = move_toward(beam.color.a,0.0,delta)
 
func set_active_state(state: bool) -> void:
	active = state
	set_collision_layer_value(1,active)
	set_collision_layer_value(2,active)
	set_collision_layer_value(3,active)
	if !active:
		run_time = 0.0
