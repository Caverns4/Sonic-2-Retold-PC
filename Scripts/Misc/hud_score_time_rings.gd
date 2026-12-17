class_name HUDScoreTimeRings
extends Control

@export var enable_score: bool = true
@export var enable_time: bool = true
@export var enable_rings: bool = true
@export var enable_super: bool = true

@onready var score_counter: Sprite2D = $Score
@onready var time_counter: Sprite2D = $Time
@onready var rings_counter: Sprite2D = $Rings
@onready var super_icon: Sprite2D = $Icon
@onready var super_animator: AnimationPlayer = $Icon/IconAnim

@onready var score_text : Label = $Score/ScoreNumber
@onready var time_text : Label = $Time/TimeNumbers
@onready var ring_text : Label = $Rings/RingCount

@onready var time_red : Sprite2D = $Time/Red
@onready var ring_red : Sprite2D = $Rings/Red

@onready var flash_timer: Timer = $FlashTimer

var player: Player2D
var player3D: PhysicsPlayer3D

var current_rings: int = 0
var current_time: float = 0.0

var flash_state: bool = false

func _ready() -> void:
	if Global.two_player_mode:
		enable_score = false
	else:
		update_score(Global.score)
	super_animator.play("RESET")
	_set_hud_text_visibility()


func setup(new_player: Node) -> void:
	disconnect_signals()
	if new_player is Player2D:
		player = new_player
		player.update_ring_count.connect(update_rings)
		player.update_score.connect(update_score)
	else:
		player3D = new_player
		player3D.update_ring_count.connect(update_rings)
		

func disconnect_signals()->void:
	if player and player.update_ring_count.is_connected(update_rings):
		player.update_ring_count.disconnect(update_rings)
		player.update_score.disconnect(update_score)
	if player3D and player3D.update_ring_count.is_connected(update_rings):
		player3D.update_ring_count.disconnect(update_rings)
		player3D.update_score.disconnect(update_score)

func update_score(score: int) -> void:
	$Score/ScoreNumber.text = "%6d" %min(score,999999)


func update_rings(new_count: int) -> void:
	if player:
		$Rings/RingCount.text = "%3d" %player.rings
		var super_ready: bool = player.super_form_ready()
		if super_ready and current_rings > 50:
			super_animator.play("Super")
		elif !super_ready:
			super_animator.play("RESET")
	elif player3D:
		$Rings/RingCount.text = player3D.ring_count
	current_rings = new_count


func update_time(count: float) -> void:
	var hud_time: float = min(count,Global.maxTime-0.001)
	@warning_ignore("integer_division")
	var hud_time_minutes: int = int(hud_time)/60
	var hud_time_seconds: int = int(hud_time)%60
	var hud_time_hundredths:int = int(hud_time * 100) % 100
	var time_now: String = "%2d:%02d:%02d" % [hud_time_minutes,hud_time_seconds,hud_time_hundredths]
	time_text.text = time_now


func _set_hud_text_visibility() -> void:
	var elements: Array[Sprite2D] = [score_counter,time_counter,rings_counter,super_icon]
	var flags: Array[bool] = [enable_score,enable_time,enable_rings,enable_super]
	var current_y: int = 8
	for i: int in elements.size():
		elements[i].visible = flags[i]
		if elements[i].visible:
			elements[i].position.y = current_y
			current_y += 16


func _on_flash_timer_timeout() -> void:
	flash_state = !flash_state
	ring_red.visible = (flash_state and current_rings == 0)
	time_red.visible = (flash_state and Global.levelTime >= 60*9)
