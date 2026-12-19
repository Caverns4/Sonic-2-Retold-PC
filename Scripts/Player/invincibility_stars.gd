extends Node2D


var RotatingParticle: PackedScene = preload("res://Entities/Misc/RotatingParticle.tscn")

@onready var stars: Array[AnimatedSprite2D] = [$StarGenerator1,$StarGenerator2]

func _process(delta: float) -> void:
	if (visible):
		for i in stars:
			i.position = i.position.rotated(deg_to_rad(360*delta*4))
			i.visible = visible

		if (fmod(Global.globalTimer,0.1)+delta > 0.1) and visible:
			var star: Node2D = RotatingParticle.instantiate()
			var starPart: Node2D = star.get_node("GenericParticle")
			star.top_level = true
			star.global_position = global_position
			starPart.getTarget = self
			add_child(star)
			var options: Array[StringName] = ["StarSingle","StarSinglePat2","default"]
			starPart.play(options[round(randf()*2)])
			starPart.frame = randf_range(0,2)
			starPart.velocity = get_parent().velocity
			starPart.position = stars[0].global_position-global_position
