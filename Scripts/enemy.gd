
extends CharacterBody2D

signal enemy_defeated
signal player_detected

@export var base_speed: float = 100.0
@export var patrol_range: float = 100.0
@export var gravity: float = 980.0

var active_sprite: AnimatedSprite2D
var current_wave: int = 1
var speed: float = 100.0
var spawn_position: Vector2
var patrol_direction: int = 1
var player: CharacterBody2D = null
var can_be_hit: bool = false
var is_killing_player = false
var is_invincible: bool = false
var blink_timer: float = 0.0
var blink_interval: float = 0.1
var patrol_cooldown = 0.0
var is_dead: bool = false

# ✅ ADD AREA2D COLLISION DETECTOR
var collision_area: Area2D = null

func _ready():
	is_killing_player = false
	is_dead = false
	add_to_group("enemy")
	spawn_position = global_position
	
	# Set proper collision layers
	collision_layer = 2  # Enemy is on layer 2
	collision_mask = 1 | 4  # Detect player (layer 1) and world (layer 3)
	
	_enable_collisions_and_layers()	
	force_floor_snap()
	
	# Make all enemies ignore collisions with each other
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self and e.has_method("add_collision_exception_with"):
			add_collision_exception_with(e)
	
	player = get_tree().get_first_node_in_group("player")
	
	if speed == 0:
		speed = base_speed
	
	patrol_direction = 1 if randf() > 0.5 else -1
	_setup_sprite()
	
	# ✅ CREATE AREA2D AFTER EVERYTHING ELSE IS READY
	call_deferred("_setup_collision_area")

func _setup_collision_area():
	collision_area = Area2D.new()
	collision_area.name = "PlayerDetectionArea"
	collision_area.collision_layer = 0  # Don't report on any layer
	collision_area.collision_mask = 1   # Only detect player (layer 1)
	
	# ✅ CRITICAL: Add to scene FIRST before creating shapes
	add_child(collision_area)
	
	# ✅ CRITICAL FIX: Use RectangleShape2D instead of CircleShape2D
	var area_shape = CollisionShape2D.new()
	var rectangle = RectangleShape2D.new()
	rectangle.size = Vector2(60, 80)  # Match your enemy sprite size
	area_shape.shape = rectangle
	area_shape.position = Vector2(0, 0)  # Center of enemy
	
	collision_area.add_child(area_shape)
	
	# Connect signals
	collision_area.body_entered.connect(_on_player_collision_area_entered)
	
	# Enable monitoring
	collision_area.monitoring = true
	collision_area.monitorable = false

# ✅ IMMEDIATE COLLISION RESPONSE

func _on_player_collision_area_entered(body: Node2D):
	#print("🔴 AREA2D DETECTED PLAYER COLLISION! Body: ", body.name if body else "null")
	if body and body.is_in_group("player") and not is_killing_player and not is_dead:
		#print("💀 TRIGGERING GAME OVER FROM AREA2D - Enemy flip: ", active_sprite.flip_h)
		_trigger_game_over(body)

func force_floor_snap():
	velocity.y = 500
	move_and_slide()

func _on_detection_area_body_entered(body: Node):
	if body and body.is_in_group("player"):
		player_detected.emit()
					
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
	can_be_hit = true

func _physics_process(delta):
	if is_dead:
		return
		
	# Apply gravity
	if not is_on_floor():
		velocity.y += gravity * delta
		if not is_invincible:
			is_invincible = true
	else:
		if is_invincible:
			is_invincible = false
			if active_sprite and active_sprite.animation != "appear":
				can_be_hit = true
			if active_sprite:
				active_sprite.modulate = Color(1, 1, 1)

	if player and is_instance_valid(player):
		var player_distance = global_position.distance_to(player.global_position)
		
		if player_distance <= 150.0:  # Chase range
			_chase_player()
		else:
			_patrol()
	else:
		_patrol()
	
	# ✅ 3. MOVE THE ENEMY
	move_and_slide()
	
	# Handle blinking effect while invincible
	if is_invincible and active_sprite:
		blink_timer += delta
		if blink_timer >= blink_interval:
			blink_timer = 0
			if active_sprite.modulate.a > 0.5:
				active_sprite.modulate = Color(1, 1, 1, 0.3)
			else:
				active_sprite.modulate = Color(1, 1, 1, 1.0)

	# ✅ CONTINUOUS DISTANCE CHECK EVERY FRAME
	if not is_killing_player and not is_dead:
		_check_distance_to_player()
		_check_player_collision()
	
	_update_sprite()

# ✅ MOST RELIABLE: Distance checking every frame
func _check_distance_to_player():
	if not player or not is_instance_valid(player):
		return
	
	var distance = global_position.distance_to(player.global_position)
	
	# ✅ INCREASED DETECTION RADIUS
	if distance < 40.0:
		print("📏 DISTANCE CHECK DETECTED COLLISION: ", distance)
		_trigger_game_over(player)

# ✅ Check slide collisions from move_and_slide
func _check_player_collision():
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		
		if collider and collider.is_in_group("player"):
			print("🎯 SLIDE COLLISION DETECTED PLAYER!")
			_trigger_game_over(collider)
			return

# ✅ Game over trigger - with protection against multiple calls
func _trigger_game_over(hit_player):
	if is_killing_player or is_dead:
		return
		
	is_killing_player = true
	is_dead = true
	set_physics_process(false)
	velocity = Vector2.ZERO
	
	# Disable the Area2D to prevent duplicate triggers
	if collision_area and is_instance_valid(collision_area):
		collision_area.monitoring = false
	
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
			#main.reset_game()
			Global.final_score = main.player_score
		
		get_tree().change_scene_to_file("res://Scenes/game_over_scene.tscn")

func _update_sprite():
	if not active_sprite or not is_instance_valid(active_sprite):
		return
	
	# ✅ CRUCIAL: Only flip during PATROL, not during chase
	if player and is_instance_valid(player):
		var player_distance = global_position.distance_to(player.global_position)
		
		# Only flip when NOT chasing (patrol mode)
		if player_distance > 150.0:  # Patrol range
			if abs(velocity.x) > 1:
				active_sprite.flip_h = (velocity.x > 0)
		
	else:
		# No player, just patrol flipping
		if abs(velocity.x) > 1:
			active_sprite.flip_h = (velocity.x > 0)
	
	# Animation
	if velocity.length() > 10:
		active_sprite.play("run")
	else:
		active_sprite.play("idle")

func _patrol():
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
		patrol_cooldown -= get_physics_process_delta_time()
		
	velocity.x = patrol_direction * (speed * 0.5)

#func _chase_player():
	#if not player or not is_instance_valid(player):
		#return
	#
	## ✅ ALWAYS FACE PLAYER DURING CHASE
	#var direction_x = sign(player.global_position.x - global_position.x)
	#velocity.x = direction_x * speed
	#
	## ✅ FORCE SPRITE TO FACE PLAYER 
	#active_sprite.flip_h = (direction_x > 0)
func _chase_player():
	if not player or not is_instance_valid(player):
		return
	
	# ✅ ALWAYS FACE PLAYER regardless of vertical distance
	var direction_x = sign(player.global_position.x - global_position.x)
	active_sprite.flip_h = (direction_x > 0)
	
	# ✅ ONLY MOVE if player is on similar elevation
	var vertical_distance = abs(player.global_position.y - global_position.y)
	if vertical_distance < 80:
		velocity.x = direction_x * speed
	else:
		velocity.x = 0  # Stop moving but keep facing player

func _on_hit() -> void:
	if not can_be_hit or is_dead:
		return

	is_dead = true
	
	if active_sprite.name == "Aswang":
		SoundManager.play_sound(SoundManager.enemy1_death_sound)
	elif active_sprite.name == "Tikbalang":
		SoundManager.play_sound(SoundManager.enemy2_death_sound)
	elif active_sprite.name == "Manananggal":
		SoundManager.play_sound(SoundManager.enemy3_death_sound)

	set_physics_process(false)
	velocity = Vector2.ZERO
	call_deferred("_disable_collisions_and_layers")

	if active_sprite and is_instance_valid(active_sprite):
		if active_sprite.sprite_frames.has_animation("die"):
			active_sprite.play("die")
			await active_sprite.animation_finished
		else:
			await get_tree().create_timer(0.5).timeout

	emit_signal("enemy_defeated")
	queue_free()

func _disable_collisions_and_layers():
	collision_layer = 0
	collision_mask = 0
	if collision_area and is_instance_valid(collision_area):
		collision_area.monitoring = false
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", true)

func _enable_collisions_and_layers():
	collision_layer = 2
	collision_mask = 1 | 4
	if collision_area and is_instance_valid(collision_area):
		collision_area.monitoring = true
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", false)
