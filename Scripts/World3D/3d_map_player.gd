class_name Player3D
extends CharacterBody3D


@onready var player_skin: Node3D = $Sonic #TODO: Create resources
var animator: AnimationPlayer = null

const SPEED = 6.0
const JUMP_VELOCITY = 6.5

var jump_sfx: AudioStream = preload("res://Audio/SFX/Player/s2br_Jump.wav")

var attacking_animations: Array[StringName] = ["Roll"]
var is_attacking: bool = false :
	get:
		if animator and attacking_animations.has(animator.current_animation):
			return true
		return false

## TODO: Make an actual reasource to load these things.
var player_mdoels: Array[Resource] = [
	load("res://Models/Player/Eggman.glb"),
	load("res://Models/Player/Sonic.glb"),
	load("res://Models/Player/Miles.glb"),
	load("res://Models/Player/Knuckles.glb"),
	load("res://Models/Player/Miles.glb"),
	load("res://Models/Player/Mighty.glb"),
	load("res://Models/Player/Sonic.glb"),
	load("res://Models/Player/Sonic.glb"),
]

func _ready() -> void:
	player_skin.queue_free()
	var new_player: Node3D = player_mdoels[Global.PlayerChar1].instantiate()
	add_child(new_player)
	player_skin = new_player
	await get_tree().process_frame
	for i in player_skin.get_children():
		if i is AnimationPlayer:
			animator = i
			animator.playback_default_blend_time = 0.5
			break

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta * 1.2

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		animator.play("Roll")
		SoundDriver.play_sound(jump_sfx)

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	if direction.length() > 1.0:
		direction = direction.normalized()
	if direction:
		velocity.x = move_toward(velocity.x, direction.x * SPEED, SPEED*delta)
		velocity.z = move_toward(velocity.z, direction.z * SPEED, SPEED*delta)
		
		var new_rotation_y: float = lerp_angle(player_skin.rotation.y,
		atan2(velocity.x,velocity.z), delta*60.0)
		player_skin.rotation.y = new_rotation_y
		
		
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED*delta)
		velocity.z = move_toward(velocity.z, 0, SPEED*delta)

	move_and_slide()
	do_animation()
	set_collision_mask_value(21,!is_attacking)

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
