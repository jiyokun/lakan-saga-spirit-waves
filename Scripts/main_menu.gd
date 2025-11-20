#mein_menu.gd
extends Control

func _ready():
	# Start BGM when main menu loads
	SoundManager.play_bgm()

func _on_start_button_pressed():
	await Global.play_sound_and_wait(SoundManager.button_sound)	
	get_tree().change_scene_to_file("res://Scenes/tutorial.tscn")
	
func _on_credits_button_pressed():	
	await Global.play_sound_and_wait(SoundManager.button_sound)
	get_tree().change_scene_to_file("res://Scenes/credits.tscn")
