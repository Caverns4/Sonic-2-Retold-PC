extends Sprite2D

var defaultPosition: Vector2 = position

var tails: PackedScene = load("res://Graphics/Players/PlayerAnimations/miles_tails.tscn")

@onready var animator: AnimationPlayer = $"../PlayerAnimation"

func _ready() -> void:
	var tails_scene: Sprite2D = tails.instantiate()
	add_child(tails_scene)
	animator.animation_started.connect(tails_scene._on_PlayerAnimation_animation_started)
	tails_scene.player = get_parent().get_parent()
	animator.animation_started.connect(_on_PlayerAnimation_animation_started)

func _on_PlayerAnimation_animation_started(anim_name: StringName) -> void:
	# handle tails positions based on parents animation
	match (anim_name):
		"roll":
			position = defaultPosition+Vector2(0,4)
		_:
			position = defaultPosition
