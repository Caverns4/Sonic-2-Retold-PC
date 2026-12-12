class_name Player3D
extends CharacterBody3D

var character: int = Global.CHARACTERS.SONIC
var character_data: CharacterData = null

@onready var player_skin: Node3D = $Sonic #TODO: Create resources
@onready var floor_sensor: RayCast3D = $FloorSensor
@onready var invincible_time: Timer = $Timers/InvincibleTimer
@onready var speed_shoes_time: Timer = $Timers/SpeedShoesTime
@onready var invulnerable_time: Timer = $Timers/InvulnerableTime
@onready var animator: AnimationPlayer = null

## TODO: Rework all of this into a resource.
const SPEED: float = 6.0*2
const ACCEL: float = 12.0
const BRAKE: float = 32.0
const SLOPE_RESIST: float = 20.0
var JUMP_VELOCITY: float = 6.5
const AIR_DRAG: float = 0.5
const TILT_SPEED: float = 24.0


const REPEL_LOCK_TIME: float = 0.5

var jump_sfx: AudioStream = preload("res://Audio/SFX/Player/s2br_Jump.wav")
var ring_sfx: AudioStream = preload("res://Audio/SFX/Objects/RingStereo.wav")

var speed: float = 0.0

var control_lock: float = 0.0

var ring_count: int = 0
var attacking_animations: Array[StringName] = ["Roll"]
var is_attacking: bool = false :
	get:
		if animator and attacking_animations.has(animator.current_animation):
			return true
		return false

#signals, mostly unused currently.
signal update_ring_count(amt: int)
signal update_life_count(amt: int)
signal invincibility_over
signal speed_shoes_over
signal turn_super


func _ready() -> void:
	player_skin.queue_free()
	
	character = Global.PlayerChar1
	# Character settings
	character_data = Global.character_resources.get(character,Global.CHARACTERS.SONIC)
	
	var new_player: Node3D = character_data.character_3D_model.instantiate()
	add_child(new_player)
	player_skin = new_player
	
	await get_tree().process_frame
	for i in player_skin.get_children():
		if i is AnimationPlayer:
			animator = i
			animator.playback_default_blend_time = 0.25
			break
	if Global.PlayerChar1 == Global.CHARACTERS.KNUCKLES:
		JUMP_VELOCITY = 6.0

func _physics_process(delta: float) -> void:
	_align_to_floor(delta)
	
	if !is_on_floor():
		velocity += get_gravity() * delta * 1.2
	elif is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		velocity += up_direction * JUMP_VELOCITY
		animator.play("Roll")
		SoundDriver.play_sound(jump_sfx)

	# Split velocity into "along up" and "along the surface".
	var vertical_vel: Vector3 = up_direction * velocity.dot(up_direction)
	var linear_velocity: Vector3 = velocity - vertical_vel

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if control_lock > 0.0:
		input_dir = Vector2.ZERO
		control_lock -= delta
	var direction: Vector3 = (global_basis * Vector3(input_dir.x, 0, input_dir.y))
	if direction.length() > 1.0: direction = direction.normalized()
	if direction:
		var is_braking: bool = linear_velocity.dot(direction) < 0.0
		if is_braking: #Braking, in air or on the ground.
			linear_velocity = linear_velocity.move_toward(direction*SPEED,BRAKE*delta)
		elif speed > SPEED and is_on_floor(): #Over top speed on ground
			var steering: Vector3 = linear_velocity.move_toward(direction*SPEED,ACCEL*delta)
			linear_velocity = steering.normalized() * speed
		elif speed > SPEED and !is_on_floor():
			linear_velocity *= exp(-AIR_DRAG * delta)
		else: #Below or equal top speed, or in air
			linear_velocity = linear_velocity.move_toward(direction*SPEED,ACCEL*delta)
		
		if is_on_floor():
			linear_velocity = _do_slope_resist(linear_velocity,delta)
		
		var local_vel: Vector3 = global_basis.inverse() * linear_velocity
		
		
		var new_rotation_y: float = lerp_angle(player_skin.rotation.y,
		atan2(local_vel.x,local_vel.z), delta*60.0)
		player_skin.rotation.y = new_rotation_y
		
		
	else:
		linear_velocity = linear_velocity.move_toward(Vector3.ZERO, ACCEL * delta)
	speed = linear_velocity.length()
	velocity = linear_velocity + vertical_vel

	move_and_slide()
	if is_on_floor() and up_direction.dot(Vector3.UP) < 0.6 and speed < 2.0:
		_do_slope_repel()
	
	do_animation()
	set_collision_mask_value(21,!is_attacking)


func _align_to_floor(delta: float) -> void:
	var up: Vector3 = up_direction
	var new_up: Vector3
	if is_on_floor():
		new_up = get_floor_normal()
		velocity = Quaternion(up, new_up) * velocity
	else:
		var weight: float = 1.0 - exp(-8.0 * delta)
		if up_direction.dot(Vector3.UP) < -0.99:
			new_up = (up_direction + global_basis.x * 0.5).normalized()  # dodge the upside-down slerp edge case
		else:
			new_up = up_direction.slerp(Vector3.UP, weight).normalized()

	up_direction = new_up
	_xform_to_up(delta)
	_correct_heading()

# If the player is on an even floor, fix the controls. 
func _correct_heading() -> void:
	if up_direction.dot(Vector3.UP) < 0.7: return

	var up: Vector3 = global_basis.y
	var forward: Vector3 = (Vector3.BACK - up * Vector3.BACK.dot(up)).normalized()
	var right: Vector3 = up.cross(forward)

	# Remember where the skin is facing in the world, rebuild the body, then restore it
	var skin_basis: Basis = player_skin.global_basis
	global_basis = Basis(right, up, forward)
	player_skin.global_basis = skin_basis

# Shift the player towards the floor they should be on.
func _xform_to_up(delta: float) -> void:
	var up_dir: Vector3 = global_basis.y
	var full_turn: Quaternion = Quaternion(up_dir, up_direction)
	var next_xform: Quaternion = Quaternion.IDENTITY.slerp(full_turn, TILT_SPEED*delta)
	global_basis = (Basis(next_xform) * global_basis).orthonormalized()

func _do_slope_resist(linear_velocity: Vector3, delta: float) -> Vector3:
	var downhill: Vector3 = Vector3.DOWN - up_direction * Vector3.DOWN.dot(up_direction)
	return linear_velocity + downhill * SLOPE_RESIST * delta


# Stop treating this surface as the floor
func _do_slope_repel() -> void:
	velocity += Vector3.UP
	up_direction = Vector3.UP
	control_lock = REPEL_LOCK_TIME


## Placeholder until I code a proper animation system
func do_animation() ->void:
	if !animator: return
	if is_on_floor():
		if velocity.length() >= 0.1:
			if velocity.length() > 5.5:
				animator.play("Run")
			else:
				animator.play("Jog")
			animator.speed_scale = velocity.length() / 3
		else:
			animator.speed_scale = 1.0
			animator.play("Idle")
	else:
		animator.speed_scale = 1.0

## Add amt amount of rings to the player's ring count.
func get_ring(amt: int = 1) -> void:
	SoundDriver.play_sound2(ring_sfx)
	ring_count += amt
	update_ring_count.emit(ring_count)

func update_lives_by(amt: int) -> void:
	Global.lives += amt
	update_life_count.emit(amt)

func hit_player(damagePoint: Vector3 = global_position) -> void:
	pass

func kill(soundID: int = 6) -> void:
	pass

func set_invincibility_time(time: float) -> void:
	if invincible_time.is_stopped() and time:
		invincible_time.start(time)

func set_speed_shoe_time(time: float) -> void:
	if speed_shoes_time.is_stopped():
		speed_shoes_time.start(time)

func set_invulnerable_time(time: float) -> void:
	if invulnerable_time.is_stopped():
		invulnerable_time.start(time)

func _on_invincibility_time_timeout() -> void:
	SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.NORMAL])


func _on_speed_shoes_time_timeout() -> void:
	SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.NORMAL])


func _on_invulnerable_time_timeout() -> void:
	pass # Replace with function body.
