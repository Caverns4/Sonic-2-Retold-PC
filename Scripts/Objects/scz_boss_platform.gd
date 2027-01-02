extends CharacterBody2D

# Very, VERY early movement test.
@onready var wall_ray: RayCast2D = $RayCast2D
@onready var platform_top: AnimatableBody2D = $PlayerCollider

const MOVE_SPEED = 60

func _ready() -> void:
	add_collision_exception_with(platform_top)
	velocity.y = MOVE_SPEED
	velocity.x = 60.0


func _physics_process(delta: float) -> void:
	wall_ray.target_position.x = 18 * sign(velocity.x)
	wall_ray.force_raycast_update()
	if wall_ray.is_colliding():
		velocity.x = 0-velocity.x
	
	
	if is_on_floor():
		velocity.y = -60.0
	else:
		velocity.y += delta*60
	move_and_slide()
