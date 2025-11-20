extends Control
@export var main_menu_scene: PackedScene 
@onready var credits = $VBoxContainer/CreditsText
@onready var back_button = $VBoxContainer2/BackButton

func _ready():
	credits.text = """ASSETS & ATTRIBUTION

CHARACTER & ENEMY DESIGNS: Jiyokun
BACKGROUND ART: Jiyokun
FOREST TILESET: 2D Pixel Art - Distant Forest 64x64 by Lifty (UNITY ASSET STORE)
https://assetstore.unity.com/packages/2d/environments/2d-pixel-art-distant-forest-64x64-194105

SOUND EFFECTS:

• SPIRIT BALL: "Whoosh - retro 8 bit" by Brukowskij
  https://uppbeat.io/sfx/whoosh-retro-8-bit/167418/57463

• ASWANG DEATH: "Zombie Groan 3" by OwNathan
  https://freesound.org/people/OwNathan/sounds/754441/

• TIKBALANG DEATH: "Monster Snarl 2" by EvanBoyerman
  https://freesound.org/people/EvanBoyerman/sounds/753854/

• MANANANGGAL DEATH: "Female Grunting For Games" by SkyRaeVoicing
  https://freesound.org/people/SkyRaeVoicing/sounds/368842/

• PLAYER DEATH SOUND:Ough! Topschool (Freesound)
  https://pixabay.com/sound-effects/ough-47202/

• MAIN GAME BGM: Game Soundtrack #5 by BloodPixelHero
  https://freesound.org/people/BloodPixelHero/sounds/707651/

• POWER-UP COLLECT: RETRO GAME COIN COLLECT by Brukowskij
  https://uppbeat.io/sfx/retro-game-coin-collect/167080/58363

• WAVE: 8bit whoosh by Ni Sound
  https://uppbeat.io/sfx/8bit-whoosh/12936/31709

Built with Godot Engine

Special Thanks:
• Game Jam Organizers
• Playtesters"""

	back_button.pressed.connect(_on_back_button_pressed)

func _on_back_button_pressed():
	if main_menu_scene:
		SoundManager.play_sound(SoundManager.button_sound)
		get_tree().change_scene_to_packed(main_menu_scene)
