extends BossBase

@export var eggman: CutsceneEggman = null
@export var laserwalls: Array[WFZBoss_Barrier]
@export var new_sky: ParallaxBackground
@export var platform_container: Node2D

# you can use these to control behaviour
var phase: int = 0
var phase_timer: float = 0

@onready var getPose: Array[Vector2] = [$LeftPoint.global_position,$RightPoint.global_position]

func _ready() -> void:
	global_position.y -= 32
	super()
	if eggman:
		await eggman.ready
		eggman.set_facing_direction(true)

func _on_boss_started() -> void:
	eggman.target_animation = "Laugh"
	for i in laserwalls:
		i.set_active_state(true)

func _physics_process(delta: float) -> void:
	if !active: return
	super(delta)
	# boss phase
	match(phase):
		0: # Intro phase
			run_intro_phase(delta)
	
	global_position.x = clampf(global_position.x,getPose[0].x,getPose[1].x)

func run_intro_phase(delta: float) -> void:
	global_position.y = move_toward(global_position.y,getPose[0].y,delta*8)
	if global_position.y == getPose[0].y:
		phase = 1
		

func on_first_defeat() -> void:
	super()
	smoke_timer.start(0.01667*7)
	eggman.target_animation = "Fear"
	new_sky.show()

func _mark_defeated() -> void:
	super()
	for i in laserwalls:
		i.set_active_state(false)
