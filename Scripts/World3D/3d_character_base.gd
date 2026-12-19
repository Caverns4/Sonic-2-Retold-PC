class_name CharacterBase3D
extends CharacterBody3D

@onready var floor_sensor: RayCast3D = $FloorSensor
@onready var animator: AnimationPlayer = null

@onready var state_container: Node = $StateContainer
@onready var states_list: Array[State3D] = []
var current_state: State3D

@export_group("Visuals and Rotation")
@export var character_puppet: Node3D = null
@export var transform_rate: float = 24.0

func _ready() -> void:
	for i in character_puppet.get_children():
		if i is AnimationPlayer:
			animator = i
			animator.playback_default_blend_time = 0.25
			animator.animation_finished.connect(_on_puppet_animation_finished)
			break
	call_deferred('setup_states')

func setup_states(state_name: StringName = &"Free") -> void:
	var entry_state: State3D = null
	states_list.clear()
	for i in state_container.get_children():
		if i is State3D:
			states_list.append(i)
			if i.state_name == state_name:
				entry_state = i
	if states_list:
		if entry_state:
			current_state = entry_state
			current_state.enter_state(false)
		else:
			current_state = states_list[0]
			current_state.enter_state(false)


func _physics_process(delta: float) -> void:
	_align_to_floor(delta)



func _align_to_floor(delta: float) -> void:
	var up: Vector3 = up_direction
	var new_up: Vector3
	if floor_sensor.is_colliding() and is_on_floor():
		new_up = get_floor_normal()
		velocity = Quaternion(up, new_up) * velocity
	else:
		## Return to upright position if not standing on a slope
		var weight: float = 1.0 - exp(-8.0 * delta)
		if up_direction.normalized().dot(Vector3.UP) < -0.99:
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
	var skin_basis: Basis = character_puppet.global_basis
	global_basis = Basis(right, up, forward)
	character_puppet.global_basis = skin_basis

# Shift the player towards the floor they should be on.
func _xform_to_up(delta: float) -> void:
	var up_dir: Vector3 = global_basis.y
	var full_turn: Quaternion = Quaternion(up_dir, up_direction)
	var next_xform: Quaternion = Quaternion.IDENTITY.slerp(full_turn, transform_rate*delta)
	global_basis = (Basis(next_xform) * global_basis).orthonormalized()


func play_puppet_animation(anim_name: StringName) -> void:
	pass

func _on_puppet_animation_finished(anim_name: StringName) -> void:
	pass
