@tool
class_name ShadowSprite
extends Node3D

@export var base_scale: float = 1.0

@onready var shadow_ray: RayCast3D = $ShadowRay
@onready var shadow_sprite: MeshInstance3D = $ShadowSprite



func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		$ShadowSprite.scale = Vector3(base_scale,1.0,base_scale)
	else:	
		_place_shadow_on_floor()

func _place_shadow_on_floor() -> void:
	if shadow_ray.is_colliding():
		shadow_sprite.global_position = shadow_ray.get_collision_point()
		var scale_factor: float = base_scale - (
		global_position.distance_to(shadow_ray.get_collision_point())/10)
		scale_factor = clampf(scale_factor,0.0,base_scale)
		shadow_sprite.scale = Vector3(scale_factor,1.0,scale_factor)
	else:
		shadow_sprite.scale = Vector3.ZERO
