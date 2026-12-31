class_name SlotMachineCage
extends Node2D

@export_enum("Points Only", "Slot Machine") var type: int = 0

var SFX: AudioStream = preload("res://Audio/SFX/Objects/s2br_CNZSlot.wav")

var ringprize: PackedScene = preload("res://Entities/Gimmicks/Ring_Prize.tscn")
var spikeprize: PackedScene = preload("res://Entities/Gimmicks/spike_prize.tscn")

const POINTS_TIME = 1.0

var player: Player2D = null
var timer: float = 2.0 # Not used for Character reels, that will be signal-based.
var sfxTimer: float = 0.0

enum SLOT{SONIC,TAILS,KNUCKLES,EGGMAN,RING,JACKPOT}

enum STATES{NONE,WAITING_REEL,GIVING_PRIZE,PRIZE_GIVEN}
var state: STATES = STATES.NONE

var reels: Array = []
var prizes: int = 0
var prize_spawn_angle: float = 0.0
var prize_nodes = []

signal PrizeGiven

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if type > 0:
		Global.slot_machines.append(self)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if player:
		timer -= delta
		$Sprite2D.frame = wrapi(round(timer*60),0,1)
		
		for i in prize_nodes:
			if !is_instance_valid(i):
				prize_nodes.erase(i)
		
		match type:
			0:
				if timer > 0.0:
					sfxTimer -= delta
					if sfxTimer < 0.0:
						SoundDriver.play_sound(SFX)
						sfxTimer = 0.25
						var play_id: int = Global.players.find(player) if Global.two_player_mode else 0
						Global.add_score_object(global_position,1,play_id)
				else:
					dropPlayer()
			_:
				match state:
					STATES.WAITING_REEL:
						sfxTimer -= delta
						if sfxTimer < 0.0:
							SoundDriver.play_sound(SFX)
							sfxTimer = 0.25
					STATES.GIVING_PRIZE:
						if prizes != 0:
							timer -= delta
							if timer < 0:
								timer = 0.1
								for i in 8:
									if prizes != 0:
										var prize = ringprize.instantiate()
										if prizes < 0:
											prize = spikeprize.instantiate()
										prize.target = player
										prize.global_position = global_position + (Vector2.UP*256).rotated(prize_spawn_angle)
										prize_spawn_angle += 45
										get_parent().add_child(prize)
										prize_nodes.append(prize)
										prizes = move_toward(prizes,0,1)
						if prizes == 0 and !prize_nodes:
							state = STATES.PRIZE_GIVEN
							Global.character_reels.is_in_use = false
							Global.character_reels.idle_timer = 5.0
							timer = 1.0
					STATES.PRIZE_GIVEN:
						timer -= delta
						if timer < 0:
							dropPlayer()
							state = STATES.NONE
							PrizeGiven.emit()
							prize_nodes.clear()


func reward_player() -> void:
	if !player: return
	if player == Global.players[0] or Global.two_player_mode:
		state = STATES.GIVING_PRIZE
		prizes = Parse_Prize()
	else:
		dropPlayer()
		state = STATES.NONE
		PrizeGiven.emit()
		prize_nodes.clear()
	

func dropPlayer() -> void:
	if player:
		#Reset this cage
		$Sprite2D.frame = 0
		timer = POINTS_TIME
		state = STATES.NONE
		sfxTimer = 0.0
		#Free the player
		player.set_state(player.STATES.AIR,player.currentHitbox.ROLL)
		player.air_control = true
		player.controlObject = null
		player.allowTranslate = false
		player = null


func _on_area_2d_body_entered(body: Node2D) -> void:
	if !player:
		if type == 0:
			player = body
			lock_player(player)
		elif type > 0 and !Global.character_reels.is_in_use:
			player = body
			lock_player(player)
			reels = determine_each_slot()
			Global.character_reels.roll_character_slots(reels,self)

func lock_player(pl: Player2D) -> void:
	pl.set_state(pl.STATES.ANIMATION)
	pl.animator.play("roll")
	pl.global_position = global_position
	pl.movement = Vector2.ZERO
	pl.controlObject = self
	state = STATES.WAITING_REEL

func determine_each_slot() -> Array[int]:
	var a: int = randi_range(SLOT.SONIC,SLOT.size()-1)
	var b: int = randi_range(SLOT.SONIC,SLOT.size()-1)
	var c: int = randi_range(SLOT.SONIC,SLOT.size()-1)
	
	while a == b and a == c:
		b = randi_range(SLOT.SONIC,SLOT.size()-1)
		c = randi_range(SLOT.SONIC,SLOT.size()-1)
	
	var p: int = randi_range(1,100)
	if p <= 5:
		b = SLOT.JACKPOT
		c = SLOT.JACKPOT
	elif p <= 20:
		b = SLOT.RING
	elif p == 67:
		a = SLOT.JACKPOT
		b = SLOT.JACKPOT
		c = SLOT.EGGMAN
	elif p == 69:
		a = SLOT.JACKPOT
		b = SLOT.SONIC
		c = SLOT.JACKPOT
	elif p > 95:
		b = a
		c = a
	
	var d: Array[int] = [a,b,c]
	return d

func Parse_Prize() -> int:
	# 3 jackpots alwas == 100 rings.
	if reels == [SLOT.JACKPOT,SLOT.JACKPOT,SLOT.JACKPOT]:
		return 100
	
	var num_jackpots: int = reels.count(SLOT.JACKPOT)
	# 5 rings per Ring
	if reels.has(SLOT.RING):
		return reels.count(SLOT.RING) * 5 * (num_jackpots + 1)
	
	var ring_reward: int = 0
	var compare: int = 0
	# Set up the base reward
	if reels.has(SLOT.SONIC):
		ring_reward = 50
		compare = SLOT.SONIC
	elif reels.has(SLOT.TAILS):
		ring_reward = 30
		compare = SLOT.TAILS
	elif reels.has(SLOT.KNUCKLES):
		ring_reward = 20
		compare = SLOT.KNUCKLES
	elif reels.has(SLOT.EGGMAN):
		ring_reward = -100
		compare = SLOT.EGGMAN
	# Check if there are any characters that break the chain.
	for character: SLOT in reels:
		if character != compare and character != SLOT.JACKPOT:
			ring_reward = 0
	# Times for the number of Jackpots if any
	ring_reward *= (num_jackpots+1)
	return ring_reward
