extends StaticBody2D

var bumperCount = 0


func physics_collision(body, _hitVector) -> void:
	# on collision bump the player away and play animation, pretty simple
	body.movement = (body.global_position-global_position).normalized()*7*60.0
	
	if body.currentState == body.STATES.JUMP: # set the state to air
		body.set_state(body.STATES.AIR)
	
	$Bumper.play("default")
	
	SoundDriver.play_sound($BumperSFX.stream)
	# score counter
	if bumperCount < 10:
		var play_id: int = Global.players.find(body) if Global.two_player_mode else 0
		Global.add_score_object(global_position,0,play_id)
		bumperCount += 1
