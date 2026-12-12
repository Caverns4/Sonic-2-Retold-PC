class_name CharacterData
extends Resource

@export var display_name: String
## Only needed if different.
@export var display_name_miles_mode: String
## Again, only if different.
@export var life_name_text: String
@export var life_icon: Texture2D = preload("res://Graphics/HUD/LifeIcon0.png")


@export_group("Graphics")
@export var character_sprite: PackedScene
@export var special_stage_sprite: PackedScene
@export var character_3D_model: Resource
@export var model_face_material: StandardMaterial3D

@export var super_palette: Resource

@export_group("Physics properties")
@export_enum("Normal","Small") var hitbox_size: int = 0

@export var jump_height: float = 6.5
@export var underwater_jump_height: float = 3.5
@export var super_jump_height: float = 6.5

@export var super_top_speed: float = 8.0
