class_name State3D
extends Node

## The name of the state.
@export var state_name: StringName = &"State"

## States should always be kept in a State container for cleanliness.
@onready var parent: CharacterBase3D = get_parent().get_parent()
@onready var player: PhysicsPlayer3D = parent as PhysicsPlayer3D


func _ready() -> void:
	pass

func can_enter_state() -> bool:
	return true

func enter_state(_params: Variant) -> void:
	pass

func exit_state() -> void:
	pass

@warning_ignore("unused_parameter")
func process_state(delta: float) -> void:
	pass
