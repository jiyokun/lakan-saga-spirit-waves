#main.gd
extends Node2D

@onready var parallax = $ParallaxBackground
@onready var player = $Player
@onready var spawn_points_container = $SpawnPoints
@onready var enemy_container = $EnemyContainer
@export var enemy_scene: PackedScene
@export var powerup_scene: PackedScene
@export var game_over_scene: PackedScene
@export var spawn_warning_scene: PackedScene
@export var spawn_warning_time: float = 1.5

var current_wave = 0
var enemies_alive = 0
var wave_in_progress = false
var spawn_positions: Array[Vector2] = []
var player_safe_radius: float = 200.0 #400.0

@onready var score_label = $CanvasLayer/UI/TopRightContainer/ScoreLabel
@onready var timer_label = $CanvasLayer/UI/TopRightContainer/TimerLabel
@onready var wave_label = $CanvasLayer/CenterUI/TopCenterContainer/WaveLabel
@onready var timer_bar = $CanvasLayer/UI/TopRightContainer/TimerBar

# Timer & Score System
@export var base_time: float = 60.0
@export var time_reduction_per_wave: float = 1.5 #3.5
@export var min_time_per_enemy: float = 1.5
@export var min_wave_time: float = 40.0
@export var kill_time_bonus: float = 4.0
@export var max_bonus_per_wave: float = 15.0
var time_remaining: float = 0.0
var consecutive_kills: int = 0
var player_score: int = 0
var time_bonus_used_this_wave: float = 0.0
var total_bonus_this_wave: float = 0.0

func _ready():
	randomize()

	var left_limit = 50
	var right_limit = 8990 - 50
	var filtered_spawns: Array[Vector2] = []

	for sp in spawn_points_container.get_children():
		if sp is Marker2D:
			var pos = sp.global_position
			if pos.x < left_limit or pos.x > right_limit:
				continue
			if _is_spawn_blocked(pos):
				continue
			filtered_spawns.append(pos)

	spawn_positions = filtered_spawns
	
	if player and is_instance_valid(player):
		player.player_died.connect(show_game_over)

	_start_next_wave()
	_update_score_ui()

func _process(delta):
	if wave_in_progress:
		time_remaining -= delta
		_update_timer_ui()
		if time_remaining <= 0:
			time_remaining = 0
			SoundManager.set_bgm_speed(1.0)
			Engine.time_scale = 0.5
			
			if player and player.has_method("lose"):
				player.lose()
				await get_tree().create_timer(0.8).timeout
				
			Engine.time_scale = 1.0
			show_game_over()

func _update_score_ui():
	score_label.text = "SCORE: %d" % player_score

func _update_timer_ui():
	var percentage = (time_remaining / base_time) * 100
	timer_bar.value = percentage
	
	timer_label.text = "TIME: %d" % ceil(time_remaining)
	
	if time_remaining < 10:
		timer_label.modulate = Color(1, 0, 0)
		timer_bar.modulate = Color(1, 0, 0)
		SoundManager.set_bgm_speed(1.2)
	elif time_remaining < 20:
		timer_label.modulate = Color(1, 1, 0)
		timer_bar.modulate = Color(1, 1, 0)
		SoundManager.set_bgm_speed(1.1)
	else:
		timer_label.modulate = Color(1, 1, 1)
		timer_bar.modulate = Color(1, 1, 1)
		SoundManager.set_bgm_speed(1.0)

func _start_next_wave():
	if not player:
		return
	
	await _cleanup_existing_enemies()
	current_wave += 1
	enemies_alive = current_wave * 5 #3
	wave_in_progress = true
	consecutive_kills = 0
	time_bonus_used_this_wave = 0.0
	total_bonus_this_wave = 0.0
	SoundManager.play_sound(SoundManager.powerup_sound)
	
	# Calculate wave time
	var enemy_count = current_wave * 3
	var time_for_wave = base_time - (min(current_wave - 1, 8) * time_reduction_per_wave)
	time_for_wave = max(time_for_wave, min_wave_time)
	
	var min_required_time = enemy_count * min_time_per_enemy
	time_remaining = max(time_for_wave, min_required_time)
	
	# ✅ SPAWN WAVE POWER-UP (Waves 2+ only)
	if current_wave >= 2:
		_spawn_wave_powerup()
	
	_show_wave_announcement()
	await get_tree().create_timer(2.0).timeout

	var used_positions: Array[Vector2] = []
	var total_spawns = spawn_positions.size()
	if total_spawns == 0:
		push_warning("⚠️ No spawn points available!")
		return

	for i in range(enemies_alive):
		var ratio = float(i) / float(enemies_alive)
		var spawn_index = clamp(int(ratio * (total_spawns - 1)), 0, total_spawns - 1)
		var base_pos = spawn_positions[spawn_index]

		var spawn_pos = base_pos + Vector2(randf_range(-50,50), 0)
		await _spawn_enemy_safe(i, spawn_pos)
		used_positions.append(spawn_pos)
		await get_tree().create_timer(0.25).timeout

# ✅ UPDATED WAVE POWER-UP SYSTEM
func _spawn_wave_powerup():
	if not powerup_scene:
		#print("❌ NO POWERUP SCENE ASSIGNED IN INSPECTOR!")
		return
	
	var powerup_types = []
	
	# Progressive unlocking by wave - ONLY SPAWN AVAILABLE TYPES
	match current_wave:
		2:
			powerup_types = ["pierce"]  # Only pierce in wave 2
		3:
			powerup_types = ["pierce", "speed"]  # Piercing + speed in wave 3
		4:
			powerup_types = ["pierce", "speed", "rapid_fire"]  # All combat powerups
		5:
			powerup_types = ["pierce", "speed", "rapid_fire", "time_bonus"]  # All powerups
		_:
			if current_wave > 5:
				powerup_types = ["pierce", "speed", "rapid_fire", "time_bonus"]  # All powerups
	
	if powerup_types.is_empty():
		return
	
	var selected_type = powerup_types[randi() % powerup_types.size()]
	var spawn_pos = _find_safe_powerup_position()
	
	var powerup = powerup_scene.instantiate()
	powerup.global_position = spawn_pos
	powerup.powerup_type = selected_type  # This determines which sprite shows!
	
	if powerup.has_signal("collected"):
		powerup.collected.connect(_on_powerup_collected)
	
	add_child(powerup)

func _find_safe_powerup_position() -> Vector2:
	if not player or not is_instance_valid(player):
		return Vector2(500, 300)  # Fallback position
	
	var player_pos = player.global_position
	var min_distance_from_player = 200.0
	
	for i in range(20):
		# Try random X positions across the level
		var test_x = randf_range(100, 8800)
		
		# ✅ RAYCAST FROM ABOVE TO FIND THE GROUND SURFACE
		var ground_pos = _find_ground_position(Vector2(test_x, 0))
		
		if ground_pos != Vector2.ZERO:
			# Position power-up slightly above ground
			var spawn_pos = ground_pos - Vector2(0, 20)
			
			if spawn_pos.distance_to(player_pos) >= min_distance_from_player:
				return spawn_pos
	
	# Fallback: Use existing spawn points
	return spawn_positions[randi() % spawn_positions.size()]

# ✅ NEW FUNCTION: Raycast to find ground surface
func _find_ground_position(from_pos: Vector2) -> Vector2:
	var space_state = get_world_2d().direct_space_state
	
	# Raycast from above the level down to find ground
	var ray_start = Vector2(from_pos.x, 50)  # Start from top
	var ray_end = Vector2(from_pos.x, 600)   # End below level
	
	var query = PhysicsRayQueryParameters2D.create(ray_start, ray_end)
	query.collision_mask = 1  # Ground layer
	query.exclude = []  # Don't exclude anything - we want ground
	
	var result = space_state.intersect_ray(query)
	
	if result:
		# Found ground! Return the collision point
		return result.position
	
	# No ground found at this X position
	return Vector2.ZERO

func _on_powerup_collected(powerup_type: String, powerup_node):
	#print("🎯 PLAYER COLLECTED POWERUP: ", powerup_type)
	SoundManager.play_sound(SoundManager.powerup_sound)
	
	match powerup_type:
		"pierce":
			if player.has_method("activate_pierce"):
				player.activate_pierce(20.0)  # 10 second pierce
			
		"speed":
			if player.has_method("activate_speed_boost"):
				player.activate_speed_boost(10.0)  # 8 second speed
			
		"rapid_fire":
			if player.has_method("activate_rapid_fire"):
				player.activate_rapid_fire(20.0)  # 12 second rapid fire
			
		"time_bonus":
			time_remaining += 15.0
			
	
	powerup_node.queue_free()

func _is_spawn_blocked(pos: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	var shape = CircleShape2D.new()
	shape.radius = 16

	var shape_transform = Transform2D(0, pos)
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = shape_transform
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var result = space_state.intersect_shape(query, 1)
	return result.size() > 0

func _spawn_enemy_safe(_index: int, spawn_pos: Vector2) -> void:
	if spawn_warning_scene:
		var warning = spawn_warning_scene.instantiate()
		warning.global_position = spawn_pos
		add_child(warning)
		warning.position += Vector2(randf_range(-20, 20), randf_range(-10, 10))
	
	# ✅ STAGGERED TIMING: Each enemy spawns slightly later than the previous
	#await get_tree().create_timer(spawn_warning_time + (index * 0.05)).timeout
	await get_tree().create_timer(spawn_warning_time).timeout
		
	var enemy = enemy_scene.instantiate()
	enemy.global_position = spawn_pos
	enemy.current_wave = current_wave
	enemy.set_physics_process(false)
	enemy_container.call_deferred("add_child", enemy)
	enemy.call_deferred("_enable_collisions_and_layers")
	
	if enemy.has_signal("enemy_defeated"):
		enemy.enemy_defeated.connect(_on_enemy_defeated)

	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(enemy):
		enemy.set_physics_process(true)

func _show_wave_announcement():
	wave_label.text = "WAVE %d" % current_wave
	wave_label.visible = true
	
	var tween = create_tween()
	tween.tween_property(wave_label, "scale", Vector2(1.5, 1.5), 0.3)
	tween.parallel().tween_property(wave_label, "modulate:a", 1.0, 0.3)
	tween.tween_property(wave_label, "scale", Vector2(1.0, 1.0), 0.5)
	tween.tween_property(wave_label, "modulate:a", 0.0, 0.5)
	await tween.finished
	wave_label.visible = false

# ✅ KEEP KILL TIME BONUS SYSTEM
func _on_enemy_defeated():
	enemies_alive -= 1
	
	# Time bonus with combo system
	var base_bonus = kill_time_bonus
	var combo_bonus = consecutive_kills * 0.3
	var total_bonus = base_bonus + combo_bonus
	
	# Apply wave penalty
	var wave_penalty = max(1.0 - (current_wave * 0.08), 0.4)
	total_bonus *= wave_penalty
	
	# Cap total bonus per wave
	if total_bonus_this_wave + total_bonus <= max_bonus_per_wave:
		time_remaining += total_bonus
		total_bonus_this_wave += total_bonus
	
	consecutive_kills += 1
	player_score += 100 + (current_wave * 50) + (consecutive_kills * 10)
	_update_score_ui()
	
	if enemies_alive <= 0:
		wave_in_progress = false
		await get_tree().create_timer(2.0).timeout
		_start_next_wave()

func _cleanup_existing_enemies():
	for enemy in enemy_container.get_children():
		if is_instance_valid(enemy):
			enemy.queue_free()
	
	await get_tree().create_timer(0.1).timeout

func reset_game():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy):
			enemy.is_killing_player = false
			enemy.is_dead = false
	
	if player and is_instance_valid(player):
		player.global_position = Vector2(191, 347)
		player.velocity = Vector2.ZERO
	
	await _cleanup_existing_enemies()

	enemies_alive = current_wave * 3
	wave_in_progress = true

	var used_positions: Array[Vector2] = []
	for i in range(enemies_alive):
		var spawn_pos = _pick_safe_spawn(used_positions)
		if spawn_pos == Vector2.ZERO:
			continue

		await _spawn_enemy_safe(i, spawn_pos)
		used_positions.append(spawn_pos)
		await get_tree().create_timer(0.25).timeout

func _pick_safe_spawn(used_positions: Array) -> Vector2:
	if spawn_positions.is_empty():
		return Vector2.ZERO

	var available = []
	for pos in spawn_positions:
		if pos in used_positions:
			continue
		available.append(pos)

	available.shuffle()
	for pos in available:
		if player and is_instance_valid(player) and pos.distance_to(player.global_position) < player_safe_radius:
			continue
		if _is_spawn_blocked(pos):
			continue
		return pos

	var fallback = spawn_positions.duplicate()
	fallback.shuffle()
	for pos in fallback:
		if player and is_instance_valid(player) and pos.distance_to(player.global_position) < player_safe_radius:
			continue
		if _is_spawn_blocked(pos):
			continue
		return pos

	return Vector2.ZERO

func show_game_over():
	set_process(false)
	
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy):
			enemy.queue_free()
	
	await get_tree().create_timer(0.1).timeout
	
	Global.final_score = player_score
	# Safe scene change
	if get_tree().current_scene == self:	
		get_tree().change_scene_to_file("res://Scenes/game_over_scene.tscn")
