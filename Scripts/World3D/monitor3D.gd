extends StaticBody3D

@export_enum(
	"Super Ring","Speed Shoes","Invincibility","Shield","Eggman","Life"
) var item_type: int = 0

var pop_sfx: AudioStream = preload("res://Audio/SFX/Objects/s2br_Destroy.wav")


@onready var icon = $Icon

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	icon.frame = item_type+2


func _on_hitbox_body_entered(body: Node3D) -> void:
	var player = body as Player3D
	if player and player.is_attacking:
		if !player.is_on_floor():
			if player.velocity.y > 0:
				player.velocity.y = abs(player.velocity.y)*2
			else:
				player.velocity.y = abs(player.velocity.y)
		SoundDriver.play_sound2(pop_sfx)
		queue_free()
