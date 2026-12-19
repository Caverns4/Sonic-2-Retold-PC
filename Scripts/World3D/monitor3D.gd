@tool
extends StaticBody3D

## The Item Type contained by default.
@export_enum("Super Ring", "Speed Shoes", "Invincibility", "Shield",
"Elec Shield", "Fire Shield", "Bubble Shield", "Unused",
"Unused", "Boost","Eggman","?", "Extra Life", "Tails Life") var item: int = 0

enum TYPE{SUPER_RING,SPEED_SHOES,INVINCIBILITY,SHIELD,
ELECSHIELD,FIRESHIELD,BUBBLESHIELD,SUPER,TELEPORT,
BOOST,EGGMAN,QMARK,LIFEP1,LIFEP2}

var pop_sfx: AudioStream = preload("res://Audio/SFX/Objects/s2br_Destroy.wav")

@onready var icon: Sprite3D = $Icon

var gift_player: PhysicsPlayer3D = null

func _ready() -> void:
	icon.frame = item+2
	if item == TYPE.LIFEP1:
		if Engine.is_editor_hint():
			icon.frame = 16
		else:
			icon.frame = 14+Global.PlayerChar1

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		icon.frame = item+2
		if item == TYPE.LIFEP1:
			icon.frame = 15
		if item == TYPE.LIFEP2:
			icon.frame = 16

func _on_hitbox_body_entered(body: Node3D) -> void:
	var player: PhysicsPlayer3D = body as PhysicsPlayer3D
	if player and player.is_attacking:
		if !player.is_on_floor():
			if player.velocity.y > 0:
				player.velocity.y = abs(player.velocity.y)*2
			else:
				player.velocity.y = abs(player.velocity.y)
		SoundDriver.play_sound2(pop_sfx)
		gift_player = player
		await destroy()

func destroy() -> void:
	$Hitbox.queue_free()
	$CollisionShape3D.queue_free()
	$Monitor.queue_free()
	var tween: Tween = create_tween()
	tween.tween_property($Icon,"global_position:y",global_position.y+2,0.35)
	await get_tree().create_timer(0.5).timeout
	give_item()
	await get_tree().create_timer(0.5).timeout
	queue_free()

func give_item() -> void:
	match  item:
		TYPE.SUPER_RING:
			gift_player.get_ring(10)
		TYPE.INVINCIBILITY:
			SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.INVINCIBLE])
			gift_player.set_invulnerable_time(20.0)
		TYPE.SPEED_SHOES:
			SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.SPEED])
			gift_player.set_speed_shoe_time(20.0)
		TYPE.LIFEP1:
			gift_player.update_lives_by(1)
			if !Global.two_player_mode:
				Global.temporary_coins += 1
			@warning_ignore("missing_await")
			SoundDriver.playExtraLifeMusic()
		
