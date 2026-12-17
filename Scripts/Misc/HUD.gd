extends CanvasLayer

# counter elements pointers
@onready var hud_p1: HUDScoreTimeRings = $HUDContainer/PanelContainer/ScoreTimeRings
@onready var hud_p2: HUDScoreTimeRings = $HUDContainer/PanelContainer2/ScoreTimeRings
@onready var life_icon_p1: LifeIcon = $HUDContainer/PanelContainer/HudLifeCounterP1
@onready var life_icon_p2: LifeIcon = $HUDContainer/PanelContainer2/HudLifeCounterP2
@onready var timeout_p1: Label = $HUDContainer/PanelContainer/CountdownP1
@onready var timeout_p2: Label = $HUDContainer/PanelContainer2/CountdownP2
@onready var panel_p1: PanelContainer = $HUDContainer/PanelContainer
@onready var panel_p2: PanelContainer = $HUDContainer/PanelContainer2
@onready var game_over_hud: Control = $GameOver

## If true, play the level card animator and use the Zone Name Text
var playLevelCard: bool = true
var end_cutscene: bool = false

enum STATES{INIT,INTRO,LEVEL,END_OF_LEVEL,CUTSCENE}
var state: STATES = STATES.INIT

var waterSourceColor: Texture2D = preload("res://Graphics/Palettes/BasePal.png")
var waterReplaceColor: Texture2D = preload("res://Graphics/Palettes/WetPal.png")

## The total number of rings required for a Perfect Bonus in this level. If 0, calculate automatically.
var ringsForPerfect: int = 0

# Used for level completion, stop loop recursions
var isStageEnding: bool = false

## level clear bonuses (check _on_CounterCount_timeout)
var timeBonus: int = 0
var ringBonus: int = 0
var perfectBonus: int = 0
var perfectEnabled: bool = true

# used for the score countdown
var accumulatedDelta: float = 0.0

# Boss-related
var boss_max_health: int = 0
var boss_current_health: int = 0

# signal that gets emited once the stage tally is over
signal tally_clear

var two_player_results: String = "res://Scene/Presentation/two_player_results.tscn"

func _ready() -> void:
	set_hud_visibility(false)
	Global.hud = self
	if Global.two_player_mode:
		$HUDContainer.size.y *= 1.4
		$HUDContainer.scale.y = 0.5
	
	timeout_p1.hide()
	timeout_p2.hide()
	if !Global.two_player_mode:
		panel_p2.hide()
	
	# If cheating, make it apparent on the HUD
	var cheating: bool = (!Global.super_ring_drain or !Global.airSpeedCap)
	if cheating:
		hud_p1.modulate = Color.RED
		hud_p2.modulate = Color.RED
	
	await get_tree().process_frame
	update_life_icons()
	var hud_list: Array[HUDScoreTimeRings] = [hud_p1,hud_p2]
	for id: int in Global.players.size():
		hud_list[id].setup(Global.players[id])



@onready var life_icons: Array[LifeIcon] = [life_icon_p1,life_icon_p2]

func update_life_icons() -> void:
	var life_counts: Array[int] = [Global.lives,Global.livesP2]
	for i in Global.players.size():
		life_icons[i].setup(Global.players[i],life_counts[i])


func initialize_hud(zone_name: String,zone_text: String,act_number: int) -> void:
	# set level name strings
	$LevelCard/LevelName.text = zone_name
	$LevelCard/Zone.text = zone_text
	# set act graphic
	$LevelCard/Act.frame = wrapi(act_number-1,0,4)
	$LevelCard/Act.visible = (act_number > 0)
	# replace "sonic" in stage clear to match the player clear string
	$LevelClear/SonicGot.text = Global.characterNames[Global.PlayerChar1-1] + " GOT"
	# set the act clear frame
	$LevelClear/Act.frame = wrapi(act_number-1,0,4)
	
	Global.stage_started.connect(_on_stage_started)
	Global.stage_clear.connect(ProcessStageClear)
	$Water/WaterOverlay.material["shader_parameter/originalPalette"] = waterSourceColor
	$Water/WaterOverlay.material["shader_parameter/swapPalette"] = waterReplaceColor
	state = STATES.INTRO
	await PlayTitleCardAnimaiton()

func set_hud_visibility(vis: bool) -> void:
	if vis:
		panel_p1.show()
		if Global.two_player_mode:
			panel_p2.show()
	else:
		panel_p1.hide()
		panel_p2.hide()

func PlayTitleCardAnimaiton() -> void:
	$LevelCard.visible = true
	# make sure level card isn't paused so it can keep playing
	$LevelCard/CardPlayer.process_mode = PROCESS_MODE_ALWAYS
	# temporarily let music play during pauses
	if SoundDriver.musicParent != null:
		SoundDriver.musicParent.process_mode = PROCESS_MODE_ALWAYS
	# pause game while card is playing
	get_tree().paused = true
	## The only difference here is the visibility of the elements.
	if !playLevelCard:
		$LevelCard/Banner.visible = false
		$LevelCard/PatternLeft.visible = false
		$LevelCard/RightRatio.visible = false
		$LevelCard/Zone.visible = false
		$LevelCard/LevelName.visible = false
		$LevelCard/Act.visible = false
		$"LevelCard/Retold Text".visible = false
	# play card animations
	$LevelCard/CardPlayer.play("Start")
	$LevelCard/CardMover.play("Slider")
	# wait for card to finish it's entrance animation, then play the end
	await $LevelCard/CardPlayer.animation_finished
	$LevelCard/CardPlayer.play("End")
	# unpause the game and set previous pause mode nodes to stop on pause
	get_tree().paused = false
	respawnPlayer()
	SoundDriver.musicParent.process_mode = PROCESS_MODE_PAUSABLE
	$LevelCard/CardPlayer.process_mode = PROCESS_MODE_PAUSABLE
	# emit stage start signal
	Global.emit_stage_started()
	# wait for title card animator to finish ending before starting the level timer
	await $LevelCard/CardPlayer.animation_finished
	Main.can_pause = true
	

func respawnPlayer() -> void:
	if Global.players and Global.players[0] is CharacterBody2D:
		var player: Player2D = Global.players[0]
		# set player's position to rings (and player 2)
		# helps sell the illusion that we reset the room
		if Global.checkpoints.size() > 0:
			for i in Global.checkpoints:
				if Global.saved_checkpoint == i.checkpoint_id:
					player.camera.global_position = i.global_position+Vector2(0,8)
					player.global_position = i.global_position+Vector2(0,8)
					Global.levelTime = Global.checkpoint_time_p1
					Global.levelTimeP2 = Global.checkpoint_time_p1
					Global.special_stage_result = false
		player.direction = 1
		# Remember to give the player's air back, they might have been under water
		# imagine if you were underwater and got sucked into another dimension only for when
		# you get back you immediately drown.
				# That's happened in real life plenty of times they just never tell you about it
				# mostly because the people this has happened to have drowned.
				# But this is Sonic the Hedgehog and not real life so this unrealistic change is fine
		player.airTimer = player.defaultAirTime
		# check for partner
		if player.partner:
			player.partner.global_position = player.global_position+Vector2(-32,0)
			player.partner.direction = 1
			player.partner.movement = Vector2.ZERO
			player.partner.velocity = Vector2.ZERO
			# reset state
			player.partner.set_state(player.partner.STATES.NORMAL)
			# play idle
			player.partner.animator.play("idle")
			# reset the partners air, imagine if you came home and from another dimension and-
			player.partner.airTimer = player.partner.defaultAirTime
				
		# reset invincibility and shoes (or super low so they player can exit these states normally)
		player.super_time = min(player.super_time,0.01)
		player.shoe_time = min(player.super_time,0.01)
		player.switch_physics()
		player.visible = true
		# reset state
		player.set_state(player.STATES.NORMAL)
		# play idle
		player.animator.play("idle")
		player.collision_layer = player.defaultLayer
		player.collision_mask = player.defaultMask

func _process(_delta: float) -> void:
	if Global.timerActive:
		hud_p1.update_time(Global.levelTime)
	if Global.timerActiveP2:
		hud_p2.update_time(Global.levelTimeP2)
	await WaterOverlay()

## Refresh the water level display.
func UpdateWaterOverlay(value: int) -> void:
	$Water/WaterOverlay.visible = (value > 0)

## Update the water level display.
func WaterOverlay() -> void:
	# get current camera
	var cam: Camera2D = GlobalFunctions.getCurrentCamera2D()
	if !Global.two_player_mode and cam != null:
		# if camera exists place the water's y position based on the screen position as the water is a UI overlay
		$Water/WaterOverlay.position.y = clamp(
			Global.waterLevel-GlobalFunctions.getCurrentCamera2D().get_screen_center_position().y+(get_viewport().get_visible_rect().size.y/2
			),0,get_viewport().get_visible_rect().size.y)
		# scale water level to match the visible screen
		$Water/WaterOverlay.scale.y = clamp(Global.waterLevel-$Water/WaterOverlay.position.y,0,get_viewport().size.y)
		$Water/WaterOverlay.visible = true
	
	# Water Overlay Elec flash
	if (Global.players.size() > 0):
		# loop through players
		for i in Global.players:
			# check if in water and has elec or fire shield
			if i.is_in_water:
				match (i.shield):
					i.SHIELDS.ELEC:
						# reset shield do flash
						i.set_shield(i.SHIELDS.NONE)
						$Water/WaterOverlay/ElecFlash.visible = true
						# destroy all enemies in near player and below water
						for j in get_tree().get_nodes_in_group("Enemy"):
							if j.global_position.y >= Global.waterLevel and i.global_position.distance_to(j.global_position) <= 256:
								if j.has_method("destroy"):
									var play_id: int = Global.players.find(i) if Global.two_player_mode else 0
									Global.add_score_object(j.global_position,Global.SCORE_COMBO[0],play_id)
									
									
									j.destroy()
						# disable flash after a frame
						await get_tree().process_frame
						$Water/WaterOverlay/ElecFlash.visible = false
					i.SHIELDS.FIRE:
						# clear shield
						i.set_shield(i.SHIELDS.NONE)

## Run Game Over routine
func DoGameOver() -> void:
	game_over_hud.setup()
	await game_over_hud.finished
	# reset game
	if Global.levelTime < Global.maxTime or (Global.lives <= 0 and Global.livesMode):
		if Global.two_player_mode and Global.players.size() > 1:
			## TODO: Dictionaries
			var results: Array[Variant] = [Global.score,Global.levelTime,Global.players[0].rings,
			Global.scoreP2,Global.levelTimeP2,Global.players[1].rings]
			Global.twoPlayActResults.append(results)
			#Set flag to load the results screen.
			await Main.change_scene(two_player_results)
		else:
			await Main.change_scene(Global.start_scene)
	else:
		Global.levelTime = 0
		Global.levelTimeP2 = 0
		await Main.change_scene("","FadeOut")


func _on_stage_started() -> void:
	set_hud_visibility(true)
	Global.levelTime = 0
	Global.levelTimeP2 = 0
	state = STATES.LEVEL

## Run Stage Clear Functionality
func ProcessStageClear() -> void:
	# initialize stage clear sequence
	if !isStageEnding:
		isStageEnding = true
		set_hud_visibility(false)
		state = STATES.END_OF_LEVEL
		# reset air in case we are under water
		_reset_air()
		
		for i:Player2D in Global.players:
			i.playerControl = -1
			i.inputs[i.INPUTS.XINPUT] = 0
			i.inputs[i.INPUTS.YINPUT] = 0
			i.inputs[i.INPUTS.ACTION] = 0
		
		if Global.players[0].totalRings >= ringsForPerfect and perfectEnabled:
			$LevelClear/PerfectBonusText.visible = true
			perfectBonus = Global.POINTS_FOR_LIFE
	
		# show level clear elements
		$LevelClear.show()
		$LevelClear/TotalText/TallyTotal.text = "%s" %Global.score
		$LevelClear/Animator.play("LevelClear")
	
		# set bonuses
		ringBonus = floor(Global.players[0].rings)*100
		$LevelClear/RingBonusText/RingBonus.text = "%6d" % ringBonus
		$LevelClear/PerfectBonusText/PerfectBonus.text = "%6d" % perfectBonus
		timeBonus = 0
		# bonus time table
		var bonusTable: Array = [
		[60*5,500],
		[60*4,1000],
		[60*3,2000],
		[60*2,3000],
		[60*1.5,4000],
		[60,5000],
		[45,10000],
		[30,Global.POINTS_FOR_LIFE],
		]
		# loop through the bonus table, if current time is less then the first value then set it to that bonus
		# you'll want to make sure the order of the table goes down in time and up in score otherwise it could cause some weirdness
		for i: Variant in bonusTable:
			if Global.levelTime < i[0]:
				timeBonus = i[1]
		# set bonus text for time
		$LevelClear/TimeBonusText/TimeBonus.text = "%6d" % timeBonus
		# wait for counter wait time to count down
		$LevelClear/CounterWait.start()
		await $LevelClear/CounterWait.timeout
		# start the level counter tally (see _on_CounterCount_timeout)
		$LevelClear/CounterCount.start()
		# initially the tick sound isn't looped, so let's make it loop
		$LevelClear/CounterSFX.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		$LevelClear/CounterSFX.play()
		await self.tally_clear
		# wait 2 seconds (reuse timer)
		$LevelClear/CounterWait.start(3)
		await $LevelClear/CounterWait.timeout
		# after clear, change to next level in Global.next_zone_pointer (you can set the next zone in the level script node)
		await Global.loadNextLevel()

func InitTimerForPlayer(index: int) -> void:
	if index == 0:
		$DeathTimers/CountdownP1.visible = true
	if index == 1:
		$DeathTimers/CountdownP2.visible = true
	$Timer.start()

func _on_timer_timeout() -> void:
	if Global.timerActive:
		Global.players[0].kill(true)
		Global.timerActive = false
		await DoGameOver()
	if Global.timerActiveP2:
		Global.players[1].kill(true)
		Global.timerActiveP2 = false
		await DoGameOver()
	#If neither are true, then both players made it past the goal.


func _on_counter_count_timeout(delta: float) -> void:
	# decrease bonuses in order, if time bonus not 0 then count time down, then do the same for rings
	# if you add other bonuses (like perfect bonus) you'll want to add it to the end of the sequence before the end
	if timeBonus > 0:
		@warning_ignore("narrowing_conversion")
		var num:int = _add_score(timeBonus,delta)
		timeBonus = num
	elif ringBonus > 0:
		@warning_ignore("narrowing_conversion")
		var num:int = _add_score(ringBonus,delta)
		ringBonus = num
	elif perfectBonus > 0:
		@warning_ignore("narrowing_conversion")
		var num:int = _add_score(perfectBonus,delta)
		perfectBonus = num
	else:
		# stop counter timer and play score sound
		$LevelClear/CounterCount.stop()
		# Don't stop the tick sound abruptly, just disable looping,
		# so it stops by itself after it plays until the end once
		$LevelClear/CounterSFX.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		$LevelClear/Score.play()
		# emit tally clear signal
		emit_signal("tally_clear")
	# set the level clear strings to the bonuses
	$LevelClear/TotalText/TallyTotal.text = "%6d" % Global.score
	$LevelClear/TimeBonusText/TimeBonus.text = "%6d" % timeBonus
	$LevelClear/PerfectBonusText/PerfectBonus.text = "%6d" % perfectBonus
	$LevelClear/RingBonusText/RingBonus.text = "%6d" % ringBonus

func _reset_air() -> void:
	for player: Player2D in Global.players:
		player.airTimer = player.defaultAirTime

## TODO: Rewrite the entire codeblock below.

## We count the number of points based on time passed since the previous frame.
func _add_score(subtractFrom: int,delta: float) -> float:
	accumulatedDelta += delta
	var standardDelta: float = 1.0 / 60.0
	var points: int = floor(accumulatedDelta / standardDelta) * 100
	if (points > subtractFrom):
		points = subtractFrom
	accumulatedDelta -= points / 100 * standardDelta
	# check if adding score would hit the life bonus
	@warning_ignore("missing_await")
	Global.check_score_life(int(points))
	subtractFrom -= points
	Global.score += points
	return subtractFrom

## Setup the intial boss meter.
func setup_boss_meter(boss: BossBase) -> void:
	$"Boss Life/BossName".text = boss.boss_name
	boss_max_health = boss.hp
	boss_current_health = boss.hp
	$"Boss Life".visible = true
	boss.got_hit.connect(boss_hit)

func update_boss_meter_max(boss: BossBase) -> void:
	boss_max_health = boss.hp
	boss_current_health = boss.hp

func boss_hit() -> void:
	boss_current_health -= 1
	@warning_ignore("integer_division")
	$"Boss Life/EggMeterFull".set_size(Vector2((128/min(boss_max_health,8))*min(boss_current_health,8),8))
	if boss_current_health <= 0:
		$"Boss Life".visible = false
