extends Area2D

@export var speed: float = 750 #500
@export var lifetime: float = 1.5
var direction: int = 1
var has_exploded: bool = false
var can_pierce: bool = false

@onready var anim = $AnimatedSprite2D
@onready var collision = $CollisionShape2D
@onready var visible_notifier = $VisibleOnScreenNotifier2D

func _ready() -> void:
	collision_layer = 2  # Enemy is on layer 2
	collision_mask = 1 | 2 | 3 | 4  # Detect player (layer 1) and world (layer 3)
	anim.play("idle")
	$Timer.wait_time = lifetime
	$Timer.start()
	connect("body_entered", Callable(self, "_on_body_entered"))
	
	# Connect the visible notifier signal
	if visible_notifier:
		visible_notifier.screen_exited.connect(_on_screen_exited)

func _physics_process(delta: float) -> void:
	if has_exploded:
		return
		
	position.x += speed * direction * delta
	anim.flip_h = (direction < 0)

	
# ✅ Detect Area2D enemies
func _on_area_entered(area: Area2D) -> void:
	if has_exploded:
		return
		
	# Check if the collided area is an enemy
	if area.is_in_group("enemy"):
		print("💥 Spirit ball hit Area2D enemy!")
		# Check if enemy is invincible
		if area.has_method("_on_hit") and not area.get("is_invincible"):
			area._on_hit()  # Call enemy's defeat logic
			_explode()
		elif area.has_method("_on_hit") and area.get("is_invincible"):
			# Enemy is invincible - pass through without damage
			print("💫 Spirit ball passed through invincible enemy")
			return  # Don't explode, let it continue
		else:
			_explode()

func enable_pierce() -> void:
	can_pierce = true
	# Optional: visual change (make it glow blue)
	modulate = Color(0.7, 0.9, 1.5)
	
func _on_body_entered(body: Node) -> void:
	if has_exploded or body.is_in_group("player"):
		return
		
	# ✅ Check if the collided body is an enemy
	if body.is_in_group("enemy"):
		body.can_be_hit = true
		#print("HELLO!")
		# Check if enemy is invincible (in air/blinking)
		if body.has_method("_on_hit") and not body.get("is_invincible"):
			body._on_hit()  # Call enemy's defeat logic
			# ✅ ONLY EXPLODE IF NOT PIERCING
			if not can_pierce:
				_explode()
		elif body.has_method("_on_hit") and body.get("is_invincible"):
			# Enemy is invincible - pass through without damage
			#print("💫 Spirit ball passed through invincible enemy")
			return  # Don't explode, let it continue
		else:
			if not can_pierce:
				_explode()
	else:
		# Hit something else (wall, etc.)
		_explode()

func _on_Timer_timeout() -> void:
	if not has_exploded:
		_explode()


# Destroy immediately when off-screen
func _on_screen_exited():
	if not has_exploded:
		queue_free()

func _explode():
	has_exploded = true
	collision.set_deferred("disabled", true)
	
	if anim.sprite_frames.has_animation("explode"):
		anim.play("explode")
		# Wait for explode animation to finish
		await get_tree().create_timer(0.5).timeout
		queue_free()
	else:
		queue_free()
