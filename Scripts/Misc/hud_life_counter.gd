class_name LifeIcon
extends Control

@onready var icon: TextureRect = $Icon
@onready var name_text: Label = $NameText
@onready var life_label: Label = $LifeText

func setup(data: CharacterData, life_count: int) -> void:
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

func update_life_text(life_count: int) -> void:
	life_count = min(life_count,100)
	life_label.text = "%s" %life_count
