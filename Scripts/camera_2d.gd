extends Camera2D

func _ready():
	limit_left = 0
	limit_right = 8970 #100000 #1280  # Match your background width
	limit_top = 0
	limit_bottom = 720  # Match your background height
	  
func shake(duration: float = 0.3, intensity: float = 5.0):  
	var original_offset = offset
	var timer = 0.0
	
	# Store get_tree() in a variable at the start
	var scene_tree = get_tree()
	
	while timer < duration and is_instance_valid(scene_tree):
		offset = original_offset + Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		timer += get_process_delta_time()
		await scene_tree.process_frame
	
	offset = original_offset
