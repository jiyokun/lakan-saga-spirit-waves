#player.gd
extends CharacterBody2D

@export var speed: float = 300
@export var jump_velocity: float = -400
@export var gravity: float = 980
@onready var anim = $LakanAnim
@onready var camera = $Camera2D
@onready var collision = $collision_idle  # Use just one collision shape
@export var spirit_ball_scene: PackedScene
@export var shoot_cooldown: float = 0.4
@export var hand_offset: Vector2 = Vector2(16, -10)

var can_shoot := true
var is_attacking := false
var attack_spawn_frame = 3
var has_spawned_spirit_ball = false
var last_direction = 1
# ✅ POWERUP VARIABLES
var base_speed: float = 300.0
var base_shoot_cooldown: float = 0.4
var pierce_active: bool = false
var speed_boost_active: bool = false
var rapid_fire_active: bool = false

signal player_died

func _ready() -> void:
	collision_layer = 1  # Player is on layer 1
	collision_mask = 1 | 2 | 4  # Detect enemies (layer 2) and world (layer 3)
	anim.animation_finished.connect(_on_attack_finished)	

func _physics_process(delta):		
	var input_dir = Input.get_axis("ui_left", "ui_right")
	velocity.x = input_dir * speed
	
	if input_dir != 0:
		last_direction = input_dir
	
	if not is_on_floor():
		velocity.y += gravity * delta

	if Input.is_action_just_pressed("ui_up") and is_on_floor():
		SoundManager.play_sound(SoundManager.jump_sound)
		velocity.y = jump_velocity
		
	# Attack input
	if Input.is_action_just_pressed("attack") and not is_attacking:
		is_attacking = true
		anim.play("attack")
		_shoot_spirit_ball()

	move_and_slide()
	
	var is_flipped = last_direction < 0
	anim.flip_h = is_flipped
	
	# Handle attack animation frame
	if is_attacking:
		if anim.frame == attack_spawn_frame and not has_spawned_spirit_ball:			
			_shoot_spirit_ball()
			has_spawned_spirit_ball = true
		if anim.frame == anim.sprite_frames.get_frame_count("attack") - 1:
			has_spawned_spirit_ball = false
			is_attacking = false

	
	if is_attacking:
		anim.play("attack")
	elif not is_on_floor():
		anim.play("jump")
	elif input_dir != 0:
		anim.play("run")
	else:
		anim.play("idle")
	
	# Flip collision once (no need for _activate_collision function)
	if is_flipped:
		collision.position.x = -abs(collision.position.x)
	else:
		collision.position.x = abs(collision.position.x)

func _shoot_spirit_ball() -> void:
	if not can_shoot:
		return

	can_shoot = false
	await get_tree().create_timer(0.1).timeout
	var ball = spirit_ball_scene.instantiate()
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector2(hand_offset.x * last_direction, hand_offset.y)
	ball.direction = last_direction
	
	# ✅ ENABLE PIERCE ON SPIRIT BALL IF ACTIVE
	if pierce_active:
		ball.enable_pierce()
	
	SoundManager.play_sound(SoundManager.shoot_sound)

	var t = get_tree().create_timer(shoot_cooldown)
	t.timeout.connect(_reset_shoot_cooldown)

func _reset_shoot_cooldown() -> void:
	can_shoot = true

func _on_attack_finished(anim_name: String = "") -> void:
	if anim_name == "attack" and is_instance_valid(anim):
		is_attacking = false

func _on_area_entered(area: Area2D):
	if area.is_in_group("enemy"):  # Make sure enemy Area2Ds are in "enemy" group
		#print("💥 Player entered enemy Area2D!")
		player_died.emit()

func lose():
	set_physics_process(false)  # This stops all movement and input processing
	velocity = Vector2.ZERO     # Stop any existing movement
	# Play lose animation (sad, disappointed, exhausted)
	if anim.sprite_frames.has_animation("lose"):
		anim.play("lose")
	else:
		# Fallback if no lose animation
		anim.play("idle")  # or whatever makes sens

func die():
	if camera and camera.has_method("shake"):
		camera.shake(0.8, 15.0)  # Longer & stronger for death
	# Stop player movement
	set_physics_process(false)
	velocity = Vector2.ZERO
	
	SoundManager.play_sound(SoundManager.player_hurt_sound)
	
	# Play death animation if available
	if anim.sprite_frames.has_animation("die"):
		anim.play("die")

	else:		
		# Fallback: wait a moment
		await get_tree().create_timer(0.5).timeout

# ✅ POWERUP METHODS
func activate_pierce(duration: float) -> void:
	
	pierce_active = true
	
	# Visual feedback (optional - make player glow blue)
	modulate = Color(0.7, 0.9, 1.2)
	
	await get_tree().create_timer(duration).timeout	
	pierce_active = false
	modulate = Color.WHITE
	

func activate_speed_boost(duration: float) -> void:
	#print("⚡ SPEED BOOST ACTIVATED FOR ", duration, " SECONDS")
	speed_boost_active = true
	speed = base_speed * 1.5  # 50% speed increase
	
	# Visual feedback (optional - make player glow yellow)
	modulate = Color(1.3, 1.3, 0.7)
		
	await get_tree().create_timer(duration).timeout	
	speed_boost_active = false
	speed = base_speed
	modulate = Color.WHITE
	

func activate_rapid_fire(duration: float) -> void:
	
	rapid_fire_active = true
	shoot_cooldown = base_shoot_cooldown * 0.4  # 60% faster shooting (0.4x cooldown)
	
	# Visual feedback (optional - make player glow red)
	modulate = Color(1.3, 0.7, 0.7)
	
	await get_tree().create_timer(duration).timeout	
	rapid_fire_active = false
	shoot_cooldown = base_shoot_cooldown
	modulate = Color.WHITE	
