extends Node2D

@onready var warningAnim = $warningAnim

func _ready():
	# Start playing the warning animation
	warningAnim.play("warning")
	
	# Optional: Add some visual effects
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fade in quickly
	warningAnim.modulate.a = 0
	tween.tween_property(warningAnim, "modulate:a", 1.0, 0.2)
	
	# Optional: Add subtle hover effect
	tween.tween_property(self, "position:y", position.y - 5, 1.5)
	
	# Wait for the spawn duration (1.5 seconds)
	await get_tree().create_timer(1.5).timeout
	
	# Fade out quickly
	tween = create_tween()
	tween.tween_property(warningAnim, "modulate:a", 0.0, 0.2)
	await tween.finished
	
	queue_free()

# Optional: Add continuous pulsing/hovering
func _process(_delta):
	# Subtle floating effect
	position.y += sin(Time.get_ticks_msec() * 0.008) * 0.3
