extends BossBase

@export var eggman: CutsceneEggman = null
@export var laserwalls: Array[WFZBoss_Barrier]
@export var new_sky: ParallaxBackground

func _ready() -> void:
	super()
	if eggman:
		await eggman.ready
		eggman.set_facing_direction(true)

func _on_boss_started() -> void:
	eggman.target_animation = "Laugh"
	for i in laserwalls:
		i.set_active_state(true)

func _process(_delta: float) -> void:
	pass


func on_first_defeat() -> void:
	super()
	smoke_timer.start(0.01667*7)
	eggman.target_animation = "Fear"
	new_sky.show()

func _mark_defeated() -> void:
	super()
	for i in laserwalls:
		i.set_active_state(false)
