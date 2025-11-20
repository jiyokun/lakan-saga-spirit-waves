extends Control

@onready var name_label = $DialogueBox/MarginContainer/VBoxContainer/NameLabel
@onready var dialogue_label = $DialogueBox/MarginContainer/VBoxContainer/DialogueLabel
@onready var continue_indicator = $DialogueBox/MarginContainer/VBoxContainer/HBoxContainer/ContinueIndicator
@onready var skip_indicator = $DialogueBox/MarginContainer/VBoxContainer/HBoxContainer/SkipIndicator
@onready var character_left = $SpriteLayer/CharacterLeft
@onready var character_right = $SpriteLayer/CharacterRight

var current_dialogue_index = 0
var current_text = ""
var current_char_index = 0
var is_typing = false
var typewriter_speed = 0.05
var typewriter_timer 

var dialogues = [
	{
		"character": "Apo Liwanag",
		"text": "Lakan, my student. The ancient monsters awaken. Aswang, Tikbalang, Manananggal... they threaten our villages.",
		"focus": "right"
	},
	{
		"character": "Lakan Dumakulem", 
		"text": "Master, what must I do? How can I combat these mythical beasts?",
		"focus": "left"
	},
	{
		"character": "Apo Liwanag",
		"text": "First, master your movement. Use the ARROW KEYS to move left and right. Press the UP ARROW to jump over obstacles and reach higher ground.",
		"focus": "right"
	},
	{
		"character": "Apo Liwanag",
		"text": "Listen carefully. You can summon spirit orbs with the [Z] key. They will only harm monsters when they are vulnerable - when they touch the ground.",
		"focus": "right"
	},
	{
		"character": "Apo Liwanag",
		"text": "When monsters float in the air or blink with invincibility, your orbs will pass through them harmlessly. Watch for their vulnerable moments!",
		"focus": "right"
	},
	{
		"character": "Lakan Dumakulem",
		"text": "So I must time my attacks carefully. What about the time?",
		"focus": "left"
	},
	{
		"character": "Apo Liwanag", 
		"text": "Each wave gives you limited time. Defeat monsters quickly to earn time bonuses. But beware - each wave brings more creatures from our folklore.",
		"focus": "right"
	},
	{
		"character": "Apo Liwanag",
		"text": "As you progress, the ancestral spirits may grant you temporary blessings. Look for glowing power-ups that appear starting from the second wave.",
		"focus": "right"
	},
	{
		"character": "Lakan Dumakulem",
		"text": "Power-ups? What kind of blessings, Master?",
		"focus": "left"
	},
	{
		"character": "Apo Liwanag",
		"text": "BLUE orbs let your spirit balls pierce through multiple enemies. ORANGE grants swift movement. YELLOW allows rapid spirit ball casting. GREEN extends your time.",
		"focus": "right"
	},
	{
		"character": "Apo Liwanag",
		"text": "But remember - these blessings are temporary. Use them wisely when you face greater challenges!",
		"focus": "right"
	},
	{
		"character": "Lakan Dumakulem",
		"text": "I understand, Master. With these skills and blessings, I will not fail you. Our people will be safe once more!",
		"focus": "left"
	},
	{
		"character": "Apo Liwanag",
		"text": "Go forth, Lakan. May the ancestral spirits guide your hands. Remember your training!",
		"focus": "right",
		"end": true
	}
]

func _ready():
	continue_indicator.visible = false
	skip_indicator.visible = true
	show_dialogue(0)

func _input(event):
	# Continue with Z key
	if event.is_action_pressed("attack"):
		if is_typing:
			complete_current_text()
		else:
			next_dialogue()
	
	# Skip all dialogues with X key
	if event.is_action_pressed("skip_dialogue"):
		skip_all_dialogues()

func show_dialogue(index):
	if index >= dialogues.size():
		end_tutorial()
		return
	
	var dialogue = dialogues[index]
	name_label.text = dialogue.character
	current_text = dialogue.text
	current_char_index = 0
	is_typing = true
	continue_indicator.visible = false
	
	dialogue_label.text = ""
	start_typewriter()
	
	# Character focus
	if dialogue.get("focus") == "left":
		character_left.modulate = Color(1, 1, 1, 1)
		character_right.modulate = Color(1, 1, 1, 0.6)
	else:
		character_left.modulate = Color(1, 1, 1, 0.6)
		character_right.modulate = Color(1, 1, 1, 1)
	
	current_dialogue_index = index

func start_typewriter():
	if current_char_index < current_text.length():
		dialogue_label.text += current_text[current_char_index]
		current_char_index += 1
		# STORE THE TIMER SO WE CAN CANCEL IT
		typewriter_timer = get_tree().create_timer(typewriter_speed)
		await typewriter_timer.timeout
		# ONLY continue if we're still typing (not cancelled by complete_current_text)
		if is_typing:
			start_typewriter()
	else:
		is_typing = false
		continue_indicator.visible = true

func complete_current_text():
	# STOP THE TYPEWRITER IMMEDIATELY
	is_typing = false
	
	# CANCEL ANY PENDING TIMER
	if typewriter_timer and typewriter_timer.time_left > 0:
		typewriter_timer.emit_signal("timeout") # Force it to finish
	
	# SHOW FULL TEXT
	dialogue_label.text = current_text
	continue_indicator.visible = true

func next_dialogue():
	show_dialogue(current_dialogue_index + 1)

func skip_all_dialogues():
	end_tutorial()

func end_tutorial():
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
