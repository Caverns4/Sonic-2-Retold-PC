extends Node3D

@export var tracking_node: Node3D

func _ready() -> void:
	pass # Replace with function body.


func _process(delta: float) -> void:
	var parent_pos: Vector3 = tracking_node.global_position
	var z: float = max(parent_pos.z,0.0)

	global_position = global_position.move_toward(
	Vector3(parent_pos.x,parent_pos.y,z),delta*16)
