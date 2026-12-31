@tool
extends StaticBody2D

@export_enum("Angled","Vertical") var type: int = 0

enum TYPE{ANGLED,VERTICAL}

@onready var sprite: Sprite2D = $Sprite2D
@onready var flip_time: Timer = $FlipTimer
@onready var overalapping_radius: Area2D = $Overlapping_Area

var flipsound: AudioStream = preload("res://Audio/SFX/Objects/CNZ_Flipper.wav")
var players: Array[Player2D] = []
var direction: int = 0

var cooldown: bool = false

func _ready() -> void:
	if Engine.is_editor_hint(): return

	if type == TYPE.ANGLED:
		direction = sign(scale.rotated(rotation).x)
		$VeritcalCollison.disabled = true
		$AngledCollision.disabled = false
		$VeritcalCollison.hide()
		sprite.frame = 0
		sprite.offset.x = 15
		overalapping_radius.monitoring = true
	else:
		direction = 0
		$VeritcalCollison.disabled = false
		$AngledCollision.disabled = true
		$AngledCollision.hide()
		sprite.frame = 4
		sprite.offset.x = 0
		overalapping_radius.monitoring = false


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		if type == TYPE.ANGLED:
			$Overlapping_Area.visible = false
			$AngledCollision.visible = true
			$VeritcalCollison.visible = false
			$Sprite2D.frame = 0
			$Sprite2D.offset.x = 15
		else:
			$Overlapping_Area.visible = false
			$AngledCollision.visible = false
			$VeritcalCollison.visible = true
			$Sprite2D.frame = 4
			$Sprite2D.offset.x = 0
		return
	
	if type == TYPE.ANGLED and !cooldown:
		var launch: bool = false
		for player in players:
			if player.ground:
				player.controlObject = self
			
			if player.controlObject == self:
				player.movement.x = 60.0 * direction
				player.apply_floor_snap()
				if player.any_action_pressed(): launch = true
		if launch: _launch_riders()

func _launch_riders() -> void:
	var success: bool = false
	for player in players:
		if player.controlObject == self:
			var offsetDiff: float = (player.global_position.x - global_position.x)*direction
			var distance: float = clamp(offsetDiff / 36, 0.0, 1.0) * 64.0
			if distance <= 0.0: continue
			var tilt: float = deg_to_rad(distance/4.0 * 1.4)
			var speed: float = 8+(distance/8.0)
			success = true
			player.disconect_from_floor()
			player.movement = Vector2(sin(tilt)*direction,-cos(tilt))*speed*60.0
			player.jump_buffer = 0.0
			player.abilityUsed = true
			player.set_state(player.STATES.AIR,player.currentHitbox.ROLL)
			player.animator.play("roll")
			player.controlObject = null
			player.allowTranslate = false
			players.erase(player)
	if success: _perform_flip(0)

func physics_collision(body: Node2D, hitVector: Vector2) -> void:
	var player: Player2D = body as Player2D
	if !player: return
	player.jump_buffer = 0.0
	if type == TYPE.VERTICAL:
		if player.ground and round(hitVector.y) == 0:
			player.set_state(player.STATES.ROLL)
			player.animator.play("roll")
			player.movement.x = 0-(hitVector.x * 960)
			_perform_flip(sign(hitVector.x))
			SoundDriver.play_sound(flipsound)
			cooldown = true
			flip_time.start()

func _perform_flip(dir: int = 1) -> void:
	SoundDriver.play_sound(flipsound)
	flip_time.start()
	cooldown = true
	if type == TYPE.ANGLED:
		sprite.frame = 1
	else:
		sprite.frame = 4 + dir

func _on_overlapping_area_body_entered(body: Player2D) -> void:
	var player: Player2D = body as Player2D
	if !player or player.controlObject: return
	
	players.append(body)
	player.direction = direction
	player.animator.play("roll")
	if !player.forceRoll:
		player.set_state(player.STATES.HANG,player.currentHitbox.ROLL)
	player.controlObject = self
	player.movement.x = 60.0 * direction
	player.apply_floor_snap()


func _on_overlapping_area_body_exited(body: Player2D) -> void:
	players.erase(body)
	var player: Player2D = body as Player2D
	if player and player.controlObject == self:
		player.set_state(player.STATES.AIR,player.currentHitbox.ROLL)
		player.controlObject = null
		player.allowTranslate = false
		if player.movement.y > 0:
			player.movement.y = 0.0


func _on_flip_timer_timeout() -> void:
	cooldown = false
	if type == TYPE.VERTICAL:
		sprite.frame = 4
	else:
		sprite.frame = 0
