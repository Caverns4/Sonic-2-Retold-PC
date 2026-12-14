extends StaticBody3D

@export var spring_power: float = 10.0

var spring_sfx: AudioStream = preload("res://Audio/SFX/Gimmicks/s2br_Spring.wav")

@onready var base_pos: Node3D = $BouncePosition

func _on_bounce_area_body_entered(body: Node3D) -> void:
	body.position.x = base_pos.global_position.x
	body.position.z = base_pos.global_position.z
	body.velocity = global_position.direction_to(
		base_pos.global_position) * spring_power
	SoundDriver.play_sound(spring_sfx)
	var player:PhysicsPlayer3D = body as PhysicsPlayer3D
	if player and !player.floor_sensor.is_colliding():
		player.animator.play("Spring",0.0)
	
