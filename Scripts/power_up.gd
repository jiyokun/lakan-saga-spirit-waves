# power_up.gd
extends Area2D

signal collected

@export var powerup_type: String = "pierce" :
	set(value):		
		powerup_type = value		
		if is_node_ready():			
			_update_sprites()
		

@onready var pierce_sprite = $PierceSprite
@onready var speed_sprite = $SpeedSprite
@onready var rapid_fire_sprite = $RapidFireSprite
@onready var time_bonus_sprite = $TimeBonusSprite

func _ready():
	
	_update_sprites()	
	# Connect collision signal
	body_entered.connect(_on_body_entered)
	
	# Floating animation
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y - 10, 0.8)
	tween.tween_property(self, "position:y", position.y, 0.8)
	tween.set_loops()

func _update_sprites():	
	
	# Hide all sprites first
	pierce_sprite.visible = false
	speed_sprite.visible = false
	rapid_fire_sprite.visible = false
	time_bonus_sprite.visible = false
	
	# Show only the active powerup sprite
	match powerup_type:
		"pierce":
			pierce_sprite.visible = true
			pierce_sprite.play("idle")
			
		"speed":
			speed_sprite.visible = true
			speed_sprite.play("idle")
			
		"rapid_fire":
			rapid_fire_sprite.visible = true
			rapid_fire_sprite.play("idle")
			
		"time_bonus":
			time_bonus_sprite.visible = true
			time_bonus_sprite.play("idle")
	

func _on_body_entered(body):
	if body.is_in_group("player"):
		#print("🎁 Powerup collected: ", powerup_type)
		collected.emit(powerup_type, self)
		queue_free()
