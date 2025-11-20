# global.gd
extends Node

var final_score = 0

# Common method for playing sound and waiting
func play_sound_and_wait(sound_resource: AudioStream) -> void:
	var sound_length = sound_resource.get_length()
	SoundManager.play_sound(sound_resource)
	await get_tree().create_timer(sound_length).timeout
