extends Control

@onready var score_label = $VBoxContainer/ScoreLabel
@onready var message_label = $VBoxContainer/MessageLabel

func _ready():
	# Set the score automatically when scene loads
	score_label.text = "Final Score: " + str(Global.final_score)
	message_label.text = _get_performance_message(Global.final_score)

func _get_performance_message(score: int) -> String:
	if score >= 50000:
		return "LEGENDARY! You've mastered the spirit arts! 🎯"
	elif score >= 35000:
		return "INCREDIBLE! Your spiritual power is immense! ⚡"
	elif score >= 25000:
		return "GREAT! You're becoming a spirit master! 🌟"
	elif score >= 15000:
		return "GOOD! You're getting the hang of it! 💫"
	elif score >= 8000:
		return "NOT BAD! Keep practicing, young spirit! 👻"
	elif score >= 3000:
		return "BEGINNER! The spirits are still testing you... 🔮"
	else:
		return "KEEP TRYING! Even masters start somewhere! 🌱"

func _on_retry_button_pressed():
	await Global.play_sound_and_wait(SoundManager.button_sound)
		#get_tree().call_deferred("change_scene_to_packed", main_scene)
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
	
