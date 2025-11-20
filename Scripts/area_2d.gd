extends Area2D
@export var game_over_scene: PackedScene

func _ready():
	# ✅ Ensure collision is enabled
	monitoring = true
	monitorable = true
	
	# ✅ Connect signal properly
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	
	if body.is_in_group("player"):
		# Trigger player death animation and screen shake
		if body.has_method("die"):
			body.die()
			await get_tree().create_timer(0.8).timeout  # Wait for death animation
				
		show_game_over()


func show_game_over():
	if game_over_scene:
		#var main = get_tree().get_root().get_node("Main")
		var main = get_tree().current_scene
		if main and "player_score" in main:
			Global.final_score = main.player_score
		#Global.final_score = main.player_score
		get_tree().call_deferred("change_scene_to_packed", game_over_scene)
