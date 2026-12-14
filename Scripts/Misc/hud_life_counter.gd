class_name LifeIcon
extends Control

@onready var icon: TextureRect = $Icon
@onready var name_text: Label = $NameText
@onready var life_label: Label = $LifeText

var player: Player2D
var player3D: PhysicsPlayer3D

func setup(new_player: Node, life_count: int) -> void:
	if new_player is PhysicsPlayer3D:
		player3D = new_player
	else:
		player = new_player
	
	var data: CharacterData = new_player.character_data
	icon.texture = data.life_icon
	var new_name: String = data.display_name
	if data.life_name_text:
		new_name = data.life_name_text
	elif Global.tails_name_cheat and data.display_name_miles_mode:
		new_name = data.display_name_miles_mode
	name_text.text = new_name.to_upper()
	life_count = min(life_count,100)
	life_label.text = "%s" %life_count
	if data.super_palette:
		icon.material = data.super_palette
	else:
		icon.material = null
	
	if !new_player.update_life_count.is_connected(update_life_text):
		new_player.update_life_count.connect(update_life_text)
	

func update_life_text(life_count: int) -> void:
	life_count = min(life_count,100)
	life_label.text = "%s" %life_count
