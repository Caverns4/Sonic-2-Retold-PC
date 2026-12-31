extends StaticBody2D

@export var spring_sfx: AudioStream = preload("res://Audio/SFX/Gimmicks/s2br_Spring.wav")

const DOWN_TIME = 1.0/30.0

var players: Array[Player2D] = []
var direction: int = 0
var downTimer: float = 0.0

## TODO: Come back later and make math for this. 
var lauchSpeeds: Array[float] = [0, 1,  1,  2,  2,  3,  3,  3,  4]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	direction = sign(scale.rotated(rotation).x)#clampf(global_scale.x,-1,1)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	downTimer -= delta
	
	if downTimer <= 0.0 and $Sprite2D.frame != 0:
		$Sprite2D.frame = 0
		SoundDriver.play_sound(spring_sfx)
		SpringCharacters()
		players = []
	
	if $Sprite2D.frame != 0:
		$CollisionPolygon2D.scale.y = 0.4
	else:
		$CollisionPolygon2D.scale.y = 1.0

func physics_collision(body: Player2D, hitVector: Vector2) -> void:
	#If player(s) are standing on the objects, detect the furthest one out.
	if hitVector.y > 0.0:
		players.append(body)
		if downTimer <= 0.0:
			var temp: float = max(abs(direction * (body.global_position.x - global_position.x)),0)
			temp -= (16*direction)
			if temp > 0:
				downTimer = DOWN_TIME
				$Sprite2D.frame = 1

func SpringCharacters() -> void:
	for player in players:
		var temp: int = round(abs((direction * (global_position.x - player.global_position.x))-24)/8)
		temp = min(max(temp,0),lauchSpeeds.size()-1)
		var speedSet: float = (lauchSpeeds[temp]) * 60
		
		player.disconect_from_floor(true)
		player.air_control = true
		player.set_state(player.STATES.AIR)
		player.movement.y = -240 - (speedSet)
		player.animator.queue("walk")
		player.animator.play("corkScrew")
		
		if abs(player.movement.x) > 360:
			speedSet *= direction
			player.movement.x -= speedSet
