class_name HUDGameOver
extends Control

signal finished

## Run Game Over routine
func setup() -> void:
	show()
	# determine if the game over is a time over (game over and time over sequences are the same but game says time)
	$Game.frame = 1 if Global.levelTime >= Global.maxTime else 0
	# play game over animation and play music
	$GameOver.play("GameOver")
	$GameOverMusic.play()
	# stop normal music tracks
	SoundDriver.music.stop()
	SoundDriver.life.stop()
	# wait for animation to finish
	await $GameOver.animation_finished
	finished.emit()
