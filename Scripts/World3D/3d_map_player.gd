class_name PhysicsPlayer3D
extends CharacterBase3D

var character: int = Global.CHARACTERS.SONIC
var character_data: CharacterData = null

@onready var invincible_time: Timer = $Timers/InvincibleTimer
@onready var speed_shoes_time: Timer = $Timers/SpeedShoesTime
@onready var invulnerable_time: Timer = $Timers/InvulnerableTime
@onready var camera: Camera3D = $CameraRig/SpringArm3D/Camera3D

@export_group("Ground movement")
const top_speed: float = 12.0
const acceleration: float = 12.0
const brake_speed: float = 32.0
const slop_resistance: float = 20.0

@export_group("Air movement")
@export var jump_vel: float = 6.5
@export var jump_hold_vel: float = 20.0
@export var air_drag: float = 0.5


const REPEL_LOCK_TIME: float = 0.5

var jump_sfx: AudioStream = preload("res://Audio/SFX/Player/s2br_Jump.wav")
var ring_sfx: AudioStream = preload("res://Audio/SFX/Objects/RingStereo.wav")

var speed: float = 0.0

var control_lock: float = 0.0

var ring_count: int = 0:
	set(value):
		ring_count = value
		update_ring_count.emit(ring_count)

var attacking_animations: Array[StringName] = [&"Roll",&"Jump"]
var is_attacking: bool = false :
	get:
		if animator and attacking_animations.has(animator.current_animation):
			return true
		return false

var has_invincibility: bool = false
var has_speed_shoes: bool = false
var is_vulnerable: bool = true

#signals, mostly unused currently.
signal update_score(amt: int)
signal update_ring_count(amt: int)
signal update_life_count(amt: int)
signal invincibility_over
signal speed_shoes_over
signal turn_super


func _ready() -> void:
	character_puppet.queue_free()
	
	character = Global.PlayerChar1
	# Character settings
	character_data = Global.character_resources.get(character,Global.CHARACTERS.SONIC)
	
	var new_player: Node3D = character_data.character_3D_model.instantiate()
	add_child(new_player)
	character_puppet = new_player
	
	await get_tree().process_frame
	super()
	
	jump_vel = character_data.jump_height

func _physics_process(delta: float) -> void:
	_align_to_floor(delta)
	if control_lock > 0.0:
		control_lock -= delta
	
	if current_state:
		current_state.process_state(delta)
	
	if !is_on_floor():
		velocity += get_gravity() * delta * 1.2
	elif is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		apply_floor_snap()
		velocity += up_direction * jump_vel
		animator.play("Roll")
		control_lock = 0.0
		SoundDriver.play_sound(jump_sfx)

	# Split velocity into "along up" and "along the surface".
	var vertical_vel: Vector3 = up_direction * velocity.dot(up_direction)
	var linear_velocity: Vector3 = velocity - vertical_vel

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	#var input_dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	#if control_lock > 0.0:
	#	input_dir = Vector2.ZERO
	#	control_lock -= delta
	#var direction: Vector3 = (global_basis * Vector3(input_dir.x, 0, input_dir.y))
	var direction: Vector3 = get_direction_from_input()
	
	if direction.length() > 1.0: direction = direction.normalized()
	if direction:
		var is_braking: bool = linear_velocity.dot(direction) < 0.0
		if is_braking: #Braking, in air or on the ground.
			linear_velocity = linear_velocity.move_toward(direction*top_speed,brake_speed*delta)
		elif speed > top_speed and is_on_floor(): #Over top speed on ground
			var steering: Vector3 = linear_velocity.move_toward(direction*top_speed,acceleration*delta)
			linear_velocity = steering.normalized() * speed
		elif speed > top_speed and !is_on_floor():
			linear_velocity *= exp(-air_drag * delta)
		else: #Below or equal top speed, or in air
			linear_velocity = linear_velocity.move_toward(direction*top_speed,acceleration*delta)
		
		if is_on_floor():
			linear_velocity = _do_slope_resist(linear_velocity,delta)
		
		var local_vel: Vector3 = global_basis.inverse() * linear_velocity
		
		
		var new_rotation_y: float = lerp_angle(character_puppet.rotation.y,
		atan2(local_vel.x,local_vel.z), delta*60.0)
		character_puppet.rotation.y = new_rotation_y
		
		
	else:
		linear_velocity = linear_velocity.move_toward(Vector3.ZERO, acceleration * delta)
	velocity = linear_velocity + vertical_vel

	move_and_slide()
	
	vertical_vel = up_direction * velocity.dot(up_direction)
	linear_velocity = velocity - vertical_vel
	speed = linear_velocity.length()
	
	if is_on_floor() and up_direction.dot(Vector3.UP) < 0.6 and speed < 2.0:
		_do_slope_repel()
	
	do_animation()
	set_collision_mask_value(21,!is_attacking)

func get_direction_from_input() -> Vector3:
	# Direction locked: keep going the way we're already going (on the ground plane only)
	if control_lock > 0.0:
		return velocity.slide(up_direction)

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction: Vector3 = (global_basis * Vector3(input_dir.x, 0, input_dir.y))
	
	direction = direction.rotated(Vector3.UP,camera.rotation.y)
	print(direction)
	return direction
	# Camera axes, flattened onto the surface plane
	var cam_forward: Vector3 = (-camera.global_basis.z).slide(up_direction)
	var cam_right: Vector3 = camera.global_basis.x.slide(up_direction)

	# Camera looking straight along "up": fall back to the camera's own up axis
	if cam_forward.length_squared() < 0.001:
		cam_forward = camera.global_basis.y.slide(up_direction)

	cam_forward = cam_forward.normalized()
	cam_right = cam_right.normalized()

	# input_dir.y is negative for "forward", so flip it
	#var direction: Vector3 = cam_right * input_dir.x + cam_forward * -input_dir.y
	return direction

func _do_slope_resist(linear_velocity: Vector3, delta: float) -> Vector3:
	var downhill: Vector3 = Vector3.DOWN - up_direction * Vector3.DOWN.dot(up_direction)
	return linear_velocity + downhill * slop_resistance * delta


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

func hit_player(damage_position: Vector3 = global_position) -> void:
	pass

func kill(sound_id: int = 6) -> void:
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
	invincibility_over.emit()
	has_invincibility = false

func _on_speed_shoes_time_timeout() -> void:
	SoundDriver.playMusic(SoundDriver.themes[SoundDriver.THEME.NORMAL])
	speed_shoes_over.emit()
	has_speed_shoes = false


func _on_invulnerable_time_timeout() -> void:
	is_vulnerable = true
