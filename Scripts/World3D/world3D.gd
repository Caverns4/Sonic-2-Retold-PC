extends Node3D

@export var music: AudioStream = preload("res://Audio/Soundtrack/s2br_Tropical.ogg")

var resultsScreen = preload("res://Scene/SpecialStage/SpecialStageResult.tscn")

# was loaded is used for room loading, this can prevent overwriting global information, see Global.gd for more information on scene loading
var wasLoaded: bool = false

func _ready() -> void:
	get_tree().paused = false
	# skip if scene was loaded
	if wasLoaded:
		return
	
	level_reset_data()
	wasLoaded = true
	

func level_reset_data() -> void:
	# music handling
	if SoundDriver.music != null:
		if music != null:
			SoundDriver.music.stream = music
			SoundDriver.themes[0] = music
			SoundDriver.music.play()
			SoundDriver.music.stream_paused = false
		else:
			SoundDriver.music.stop()
			SoundDriver.music.stream = null

	# set pausing to true
	Main.can_pause = true
