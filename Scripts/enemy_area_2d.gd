extends Area2D

signal enemy_defeated
signal player_detected

@export var base_speed: float = 100.0
@export var patrol_range: float = 100.0
@export var enemy_gravity: float = 980.0

var active_sprite: AnimatedSprite2D
var current_wave: int = 1
var speed: float = 100.0
var spawn_position: Vector2
var patrol_direction: int = 1
var player: CharacterBody2D = null
var can_be_hit: bool = true
var is_killing_player = false
var is_invincible: bool = false
var blink_timer: float = 0.0
var blink_interval: float = 0.1
var patrol_cooldown = 0.0
var is_dead: bool = false
var velocity: Vector2 = Vector2.ZERO  
var is_on_ground: bool = false

func _ready():
	is_killing_player = false
	is_dead = false
	add_to_group("enemy")
	spawn_position = global_position
	
	# Area2D collision setup
	collision_layer = 2
	collision_mask = 1 
	
	player = get_tree().get_first_node_in_group("player")
	
	if speed == 0:
		speed = base_speed
	
	patrol_direction = 1 if randf() > 0.5 else -1
	_setup_sprite()
	
	# Connect Area2D signal
	body_entered.connect(_on_body_entered)
	

func _process(delta):
	if is_dead:
		return
		
	# ✅ ADD THIS LINE - CALL GROUND CHECK EVERY FRAME
	_check_ground_collision()
	# ✅ ADD GRAVITY
	#velocity.y += enemy_gravity * delta
	
	# Apply gravity only if not on ground
	if not is_on_ground:
		velocity.y += enemy_gravity * delta
	else:
		velocity.y = 0  # Stop falling when on ground
	
	
	position += velocity * delta
	
	# Handle blinking effect while invincible
	if is_invincible and active_sprite:
		blink_timer += delta
		if blink_timer >= blink_interval:
			blink_timer = 0
			if active_sprite.modulate.a > 0.5:
				active_sprite.modulate = Color(1, 1, 1, 0.3)
			else:
				active_sprite.modulate = Color(1, 1, 1, 1.0)

	_patrol(delta)
	_update_sprite()


# ✅ ADD MANUAL GROUND COLLISION DETECTION
#func _check_ground_collision():
	#var space_state = get_world_2d().direct_space_state
	#
	## Raycast downward to detect ground
	#var ray_start = global_position
	#var ray_end = global_position + Vector2(0, 100)  # Check 50 pixels down
	#var query = PhysicsRayQueryParameters2D.create(ray_start, ray_end)
	#query.collision_mask = 1  # Check against ground layer (layer 1)
	#query.exclude = [self]  # Don't detect self
	#
	#var result = space_state.intersect_ray(query)
	#
	#if result:
		## ✅ FIX: Get the enemy's collision shape height
		#var collision_shape = $CollisionShape2D
		#var shape_height = 0
		#
		#if collision_shape and collision_shape.shape is RectangleShape2D:
			#shape_height = collision_shape.shape.size.y
		#elif collision_shape and collision_shape.shape is CircleShape2D:
			#shape_height = collision_shape.shape.radius * 2
		#else:
			#shape_height = 50  # Fallback
		#
		## ✅ Place enemy ON TOP of ground, not inside it
		#global_position.y = result.position.y - (shape_height / 2)
		#is_on_ground = true		
	#else:
		#is_on_ground = false

func _check_ground_collision():
	var space_state = get_world_2d().direct_space_state
	
	# Check 5 points across the entire enemy width to cover all gaps
	var check_points = [
		Vector2(-25, 52.5),  # Far left
		Vector2(-12, 52.5),  # Left
		Vector2(0, 52.5),    # Center
		Vector2(12, 52.5),   # Right  
		Vector2(25, 52.5)    # Far right
	]
	
	var ground_detected = false
	var highest_ground = null  # The highest ground point (lowest Y value)
	
	for point in check_points:
		var ray_start = global_position + point
		var ray_end = ray_start + Vector2(0, 50)  # Check 50px down
		
		var query = PhysicsRayQueryParameters2D.create(ray_start, ray_end)
		query.collision_mask = 1  # Ground layer
		query.exclude = [self]
		
		var result = space_state.intersect_ray(query)
		if result:
			ground_detected = true
			if highest_ground == null or result.position.y < highest_ground.position.y:
				highest_ground = result
	
	if ground_detected and highest_ground:
		# Snap to the highest ground point found
		global_position.y = highest_ground.position.y - 52.5
		is_on_ground = true
		velocity.y = 0
	else:
		is_on_ground = false
		# Optional: Add falling animation here

func _on_body_entered(body):
	if body and body.is_in_group("player") and not is_killing_player and not is_dead:
		_trigger_game_over(body)

func _trigger_game_over(hit_player):
	if is_killing_player or is_dead:
		return
		
	is_killing_player = true
	is_dead = true
	
	# Trigger player death
	if hit_player.has_method("die"):
		await hit_player.die()
		
		# Wait for animation
		if hit_player.anim.sprite_frames.has_animation("die"):
			var frame_count = hit_player.anim.sprite_frames.get_frame_count("die")
			var fps = hit_player.anim.sprite_frames.get_animation_speed("die") 
			var anim_length = frame_count / fps
			await get_tree().create_timer(anim_length).timeout
		else:
			await get_tree().create_timer(0.8).timeout		
	
	# Save score and change scene
	if is_instance_valid(get_tree()):
		var main = get_tree().current_scene
		if main and "player_score" in main:
			Global.final_score = main.player_score
		
		get_tree().change_scene_to_file("res://Scenes/game_over_scene.tscn")

func _patrol(delta):
	var left_limit = max(spawn_position.x - patrol_range, 0)
	var right_limit = min(spawn_position.x + patrol_range, 8990)
	
	if patrol_cooldown <= 0:
		if global_position.x <= left_limit and patrol_direction < 0:
			patrol_direction = 1
			patrol_cooldown = 0.05
		elif global_position.x >= right_limit and patrol_direction > 0:
			patrol_direction = -1
			patrol_cooldown = 0.05
	else:
		patrol_cooldown -= delta
	
	# Manual movement for Area2D
	position.x += patrol_direction * (speed * 0.5) * delta

func _update_sprite():
	if not active_sprite or not is_instance_valid(active_sprite):
		return
	
	# Face movement direction
	if abs(patrol_direction) > 0:
		active_sprite.flip_h = (patrol_direction > 0)
	
	# Animation - always run since we're always moving in patrol
	active_sprite.play("run")

func _setup_sprite():
	var sprite_variants = []
	
	if current_wave >= 1:
		sprite_variants.append($Aswang)
	if current_wave >= 2:
		sprite_variants.append($Tikbalang)
	if current_wave >= 3:
		sprite_variants.append($Manananggal)
	
	if sprite_variants.is_empty():
		sprite_variants.append($Aswang)
	
	active_sprite = sprite_variants[randi() % sprite_variants.size()]
	
	for sprite in [$Aswang, $Tikbalang, $Manananggal]:
		sprite.visible = false
		sprite.stop()
	
	active_sprite.visible = true
	
	if $SpawnEffect:		
		if $SpawnEffect.material == null:			
			var new_material = ParticleProcessMaterial.new()
			$SpawnEffect.material = new_material			
		
		$SpawnEffect.amount = 100
		$SpawnEffect.lifetime = 2.0
		$SpawnEffect.explosiveness = 1.0
		$SpawnEffect.one_shot = true
		$SpawnEffect.scale_amount_min = 5.0
		$SpawnEffect.scale_amount_max = 10.0
		
		$SpawnEffect.restart()
		$SpawnEffect.emitting = true
	
	active_sprite.play("appear")
	active_sprite.scale = Vector2(1.5, 1.5)
	active_sprite.modulate = Color(1.5, 1.5, 1.5)

	var tween = create_tween()
	tween.tween_property(active_sprite, "scale", Vector2(1, 1), 0.4)
	tween.parallel().tween_property(active_sprite, "modulate", Color(1, 1, 1), 0.4)
	
	await active_sprite.animation_finished
	active_sprite.play("idle")

func _on_hit() -> void:
	if not can_be_hit or is_dead:
		return

	is_dead = true
	
	# Play death sound based on enemy type
	if active_sprite.name == "Aswang":
		SoundManager.play_sound(SoundManager.enemy1_death_sound)
	elif active_sprite.name == "Tikbalang":
		SoundManager.play_sound(SoundManager.enemy2_death_sound)
	elif active_sprite.name == "Manananggal":
		SoundManager.play_sound(SoundManager.enemy3_death_sound)

	# Play death animation
	if active_sprite and is_instance_valid(active_sprite):
		if active_sprite.sprite_frames.has_animation("die"):
			active_sprite.play("die")
			await active_sprite.animation_finished
		else:
			await get_tree().create_timer(0.5).timeout

	emit_signal("enemy_defeated")
	queue_free()

func _enable_collisions_and_layers():
	collision_layer = 2
	collision_mask = 1
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", false)
