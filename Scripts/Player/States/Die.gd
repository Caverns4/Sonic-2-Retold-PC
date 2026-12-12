extends PlayerState

func state_enter() -> void:
	parent.vulnerable = false

func _physics_process(delta: float) -> void:
	# gravity
	parent.movement.y += parent.grv/GlobalFunctions.div_by_delta(delta)
	# do allowTranslate to avoid collision
	parent.allowTranslate = true
	
	if !Global.two_player_mode:
		await runDeathinSinglePlayer()
	else:
		await runDeathInTwoPlayer()

func runDeathinSinglePlayer() -> void:
	# check if main player
	if parent.playerControl == 1:
		# check if speed above certain threshold
		if parent.movement.y > 1000 and (Global.lives > 0 or !Global.livesMode) and !Global.gameOver:
			parent.movement = Vector2.ZERO
			if Global.livesMode and Global.hud:
				parent.update_lives_by(-1)
			await CheckGameOver(Global.lives,Global.levelTime)
	else:
	# if not run respawn code
		if parent.movement.y > 1000:
			parent.respawn()

func runDeathInTwoPlayer() -> void:
	if parent.playerControl == 1:
		if parent.movement.y > 1000 and Global.lives > 0 and !Global.gameOver:
			parent.movement = Vector2.ZERO
			parent.update_lives_by(-1)
			await CheckGameOver(Global.lives,Global.levelTime)
	else:
		if parent.movement.y > 1000 and Global.livesP2 > 0 and !Global.gameOver:
			parent.movement = Vector2.ZERO
			parent.update_lives_by(-1)
			await CheckGameOver(Global.livesP2,Global.levelTimeP2)

func CheckGameOver(lifeCount: int,timerVal: float) -> void:
	# check if lives are remaining or death was a time over
	if (lifeCount > 0 or (!Global.livesMode and !Global.two_player_mode)) and timerVal < Global.maxTime:
		if !Global.two_player_mode:
			await Main.change_scene("","FadeOut",1,true)
		else:
			RespawnInTwoPlayer()
	else:
		Global.gameOver = true
		# reset checkpoint time
		Global.checkpoint_time_p1 = 0
		Global.checkpoint_time_p2 = 0

func RespawnInTwoPlayer() -> void:
	parent.vulnerable = true
	parent.hitbox.disabled = false
	parent.allowTranslate = false
	parent.global_position = parent.respawnPosition
	parent.set_state(parent.STATES.NORMAL,parent.currentHitbox.NORMAL)
	parent.movement = Vector2.ZERO
	parent.velocity = Vector2.ZERO
	parent.airTimer = 1
	parent.animator.play("RESET")
	parent.collision_layer = parent.defaultLayer
	parent.collision_mask = parent.defaultMask
	parent.z_index = parent.defaultZIndex
