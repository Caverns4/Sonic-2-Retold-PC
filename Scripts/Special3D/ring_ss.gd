extends Node3D

const MAX_LIFETIME = 256.0/60.0
var scattered: bool = false
var lifetime: float = MAX_LIFETIME
var player: CharacterBody3D

var Particle: PackedScene = preload("res://Entitites3D/AnimatedParticle3D.tscn")

func _process(_delta: float) -> void:
	if (player):
		player.get_ring()
		var part: AnimatedSprite3D = Particle.instantiate()
		get_parent().add_child(part)
		part.global_position = global_position
		part.play("RingSparkle")
		queue_free()

func _on_hitbox_body_entered(body: Node3D) -> void:
	if (player != body):
		if (!scattered) or (scattered and lifetime < (3.3)):
			player = body


func _on_hitbox_body_exited(body: Node3D) -> void:
	if (player == body):
		player = null
