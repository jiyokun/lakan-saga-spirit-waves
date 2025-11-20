extends Node

# Preload your sound files here
@onready var enemy1_death_sound = preload("res://Audio/754441__ownathan__zombie-groan-3.wav")
@onready var enemy2_death_sound = preload("res://Audio/753854__evanboyerman__monster-snarl-2.wav")
@onready var enemy3_death_sound = preload("res://Audio/368842__skyraevoicing__female-grunting-for-games (mp3cut.net).mp3")

@onready var player_hurt_sound = preload("res://Audio/ough-47202.mp3")
@onready var shoot_sound = preload("res://Audio/whoosh-retro-8-bit-brukowskij-1-00-02.mp3")
@onready var jump_sound = preload("res://Audio/Jump8.wav")
@onready var powerup_sound = preload("res://Audio/retro-game-coin-collect-brukowskij-1-00-01.mp3")
@onready var wave_sound = preload("res://Audio/8bit-whoosh-ni-sound-1-00-06.mp3")
@onready var button_sound = preload("res://Audio/8bit-game-blip-bop-audio-1-00-00.mp3")
@onready var bgm_main = preload("res://Audio/Legend of the Lakan.mp3") # 707651__bloodpixelhero__game-soundtrack-5.wav

# BGM player that persists across scenes
var bgm_player: AudioStreamPlayer

func _ready():
	# Create persistent BGM player
	bgm_player = AudioStreamPlayer.new()
	add_child(bgm_player)
	bgm_player.stream = bgm_main
	bgm_player.volume_db = -10  # Adjust volume if needed
	# SET THE BGM TO LOOP
	bgm_player.finished.connect(_on_bgm_finished)

func _on_bgm_finished():
	# When BGM finishes, restart it to create a loop
	bgm_player.play()

func play_sound(sound_resource):
	var audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	audio_player.stream = sound_resource
	audio_player.play()
	audio_player.finished.connect(audio_player.queue_free)

# BGM control functions
func play_bgm():
	if not bgm_player.playing:
		bgm_player.play()

func stop_bgm():
	bgm_player.stop()

func set_bgm_speed(speed: float):
	# Adjust playback speed (pitch)
	bgm_player.pitch_scale = speed

func set_bgm_volume(volume: float):
	bgm_player.volume_db = volume
