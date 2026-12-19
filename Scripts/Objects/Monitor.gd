@tool
extends CharacterBody2D

enum STATE{NORMAL,PHYSICS,BROKEN}
var state: STATE = STATE.NORMAL

var grv: float = 0.21875
var playerTouch: Player2D = null

## The Item Type contained by default.
@export_enum("Super Ring", "Speed Shoes", "Invincibility", "Shield",
"Elec Shield", "Fire Shield", "Bubble Shield", "Super",
"Teleport", "Boost","Eggman","?", "Extra Life", "Tails Life") var item: int = 0

## The shield this monitor will give the player if they have a shield already.
@export_enum("None", "Elec Shield",
"Fire Shield", "Bubble Shield") var shieldAffinity: int = 0

enum TYPE{RING,SPEED_SHOES,INVINCIBILITY, SHIELD, ELECSHIELD, FIRESHIELD,
BUBBLESHIELD,SUPER,TELEPORT,BOOST,EGGMAN,QMARK,LIFEP1,LIFEP2}

var twoPlayerItems: Array[TYPE] = [
	TYPE.RING,
	TYPE.RING,
	TYPE.SPEED_SHOES,
	TYPE.INVINCIBILITY,
	TYPE.SHIELD,
	TYPE.TELEPORT,
	TYPE.EGGMAN,
	TYPE.LIFEP1,
	TYPE.LIFEP2
]

var Explosion: PackedScene = preload("res://Entities/Misc/BadnickSmoke.tscn")

signal destroyed

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if Global.object_table.has(get_path()):
		disable_collision()
		$Animator.play("Broken")
	if Global.two_player_mode:
		item = TYPE.QMARK
	# set frame
	$Item.frame = item+2
	# Life Icon (life icons are a special case)
	if item == TYPE.LIFEP1 and !Engine.is_editor_hint():
		if Global.livesMode:
			$Item.frame = item+2 + Global.PlayerChar1
	if item == TYPE.LIFEP2 and !Engine.is_editor_hint():
		var nextFrame: int = item+1 + Global.PlayerChar2
		$Item.frame = nextFrame
	destroyed.connect(_on_destroyed)

func _process(_delta: float) -> void:
	# update for editor
	if Engine.is_editor_hint():
		$Item.frame = item+2
		if item == TYPE.LIFEP1:
			$Item.frame = item+3
		if item == TYPE.LIFEP2:
			$Item.frame = item+3

func FrameUpdate() -> void:
	$Item.frame = item+2

func destroy() -> void:
	# deactivate
	destroyed.emit()
	# skip if not activated
	if Global.two_player_mode:
		match Global.twoPlayerItems:
			Global.ITEM_MODE.ALL_KINDS_ITEMS:
				item = twoPlayerItems.pick_random()
				$Item.frame = item+2
				if item == TYPE.LIFEP1:
					$Item.frame = item + 1 + Global.PlayerChar1
				if item == TYPE.LIFEP2:
					$Item.frame = item + Global.PlayerChar2
			Global.ITEM_MODE.TELEPORT_ONLY:
				item = TYPE.TELEPORT
				$Item.frame = item+2
			Global.ITEM_MODE.RING_ONLY:
				item = TYPE.RING
				$Item.frame = item+2
			Global.ITEM_MODE.EGGMAN_ONLY:
				item = TYPE.EGGMAN
				$Item.frame = item+2


	if item == TYPE.SHIELD and !Global.two_player_mode and playerTouch.shield > 0:
		if shieldAffinity == 1:
			item = TYPE.ELECSHIELD
		if shieldAffinity == 2:
			item = TYPE.FIRESHIELD
		if shieldAffinity == 3:
			item = TYPE.BUBBLESHIELD
		else:
			var rand: int = randi_range(0,2)
			if rand == 0:
				item = TYPE.ELECSHIELD
			elif rand == 1:
				item = TYPE.FIRESHIELD
			elif rand == 2:
				item = TYPE.BUBBLESHIELD
		$Item.frame = item + 2

	# create explosion
	state = STATE.BROKEN
	var explosion: Node2D = Explosion.instantiate()
	get_parent().add_child(explosion)
	explosion.global_position = global_position
	# set item to have a high Z index so it overlays a lot
	$Item.z_index += 1000
	# play destruction animation
	$Animator.play("DestroyMonitor")
	$SFX/Destroy.play()
	# wait for animation to finish
	await $Animator.animation_changed
	# enable effect
	match (item):
		TYPE.RING: # Rings
			playerTouch.rings += 10
			$SFX/Ring.play()
		TYPE.SPEED_SHOES: # Speed Shoes
			if !playerTouch.get("is_super"):
				playerTouch.shoe_time = 20
				playerTouch.switch_physics()
				SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.SPEED])
		TYPE.INVINCIBILITY: # Invincibility
			if !playerTouch.get("is_super"):
				playerTouch.super_time = 20
				playerTouch.shieldSprite.visible = false # turn off barrier for stars
				playerTouch.invincibility_stars.show()
				SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.INVINCIBLE])
		TYPE.SHIELD: # Shield
			playerTouch.set_shield(playerTouch.SHIELDS.NORMAL)
		TYPE.ELECSHIELD: # Elec
			playerTouch.set_shield(playerTouch.SHIELDS.ELEC)
		TYPE.FIRESHIELD: # Fire
			playerTouch.set_shield(playerTouch.SHIELDS.FIRE)
		TYPE.BUBBLESHIELD: # Bubble
			playerTouch.set_shield(playerTouch.SHIELDS.BUBBLE)
		TYPE.SUPER: # Super
			playerTouch.rings += 50
			if !playerTouch.get("is_super"):
				playerTouch.set_state(playerTouch.STATES.SUPER)
		TYPE.TELEPORT:
			pass
		TYPE.BOOST:
			pass
		TYPE.EGGMAN:
			playerTouch.hit_player(global_position,0,6)
		TYPE.QMARK:
			pass
		TYPE.LIFEP1: # 1up
			playerTouch.update_lives_by(1)
			if !Global.two_player_mode:
				Global.temporary_coins += 1
			await SoundDriver.playExtraLifeMusic()
		TYPE.LIFEP2: #2-Player 1up
			playerTouch.update_lives_by(1)
			await SoundDriver.playExtraLifeMusic()



func _physics_process(delta: float) -> void:
	if !Engine.is_editor_hint():
		# if physics are on make it fall
		if state == STATE.PHYSICS:
			var collide: KinematicCollision2D = move_and_collide(Vector2(velocity.x,velocity.y)*delta)
			velocity.y += grv/GlobalFunctions.div_by_delta(delta)
			if collide and velocity.y > 0:
				velocity = Vector2.ZERO

# physics collision check, see physics object
func physics_collision(body: Player2D, hitVector: Vector2) -> void:
	if state == STATE.BROKEN: return
	# Monitor head bouncing
	if hitVector.y < 0:
		velocity.y = -1.5*60
		state = STATE.PHYSICS
		if body.movement.y < 0:
			body.movement.y *= -1
	# check that player has the rolling layer bit set
	elif body.is_attacking():
		# Bounce from below
		if hitVector.x != 0 and body.ground:
			# check conditions for interaction (and the player is the first player)
			if body.movement.y >= 0 and body.movement.x != 0 and (
				body.playerControl == 1 or Global.two_player_mode):
					playerTouch = body
					disable_collision()
					await destroy()
					return
			else:
				# Stop horizontal movement
				body.movement.x = 0
		# check if player is actually "playable"
		if (body.playerControl == 1 or Global.two_player_mode) and (
		body.currentState != body.STATES.SPINDASH):
			if (body.animator.current_animation == "drop"):
				body.movement.y = 8*60
				body.ground = false
			elif !body.ground:
				body.movement.y = -max(120,abs(body.movement.y))
				body.ground = false
			playerTouch = body
			disable_collision()
			await destroy()
			return
		else:
			body.ground = true
			body.movement.y = 0

# insta shield should break instantly
func _on_InstaArea_area_entered(area: Area2D) -> void:
	if area.get("parent") != null:
		area.parent.movement.y *= -1
		playerTouch = area.parent
		disable_collision()
		await destroy()

func _on_destroyed() -> void:
	Global.object_table.append(get_path())

func disable_collision() -> void:
	collision_layer = 0
	collision_mask = 0
	$CollisionShape2D.queue_free()
	$InstaArea.queue_free()
	$InstaArea.queue_free()
	state = STATE.PHYSICS
	velocity.y = 0.0
