extends Node


@export var label_path: NodePath
@export var audioclick_path: NodePath
@export var json_path: String


var sfx: AudioStreamPlayer2D
var label: Label

var is_typing := false
var full_text := ""
var dialogue := []
var index := 0
var is_active := false
signal dialogue_ended
signal typing_finished

func _ready():
	label = get_node(label_path)
	sfx = get_node(audioclick_path)
	load_dialogue()
	
func load_dialogue():
	var file = FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		push_error("Dialogue file not found: %s" % json_path)
		return
	var content = file.get_as_text()
	var parsed = JSON.parse_string(content)
	if parsed == null:
		push_error("Invalid JSON")
		return

	dialogue = parsed
	index = 0
	is_active = true
	
	show_current_line()

func show_current_line():
	if index >= dialogue.size():
		end_dialogue()
		return
	
	full_text = dialogue[index]
	start_typing(full_text)
	
func _input(event):
	if not is_active:
		return
	
	if event.is_action_pressed("ui_accept"):
		if is_typing:
			is_typing = false
		else:
			index += 1
			show_current_line()
func end_dialogue():
	is_active = false
	label.text = ""
	dialogue_ended.emit()
	
	
func start_typing(text: String):
	is_typing = true
	label.text = text
	label.visible_characters = 0
	sfx.play()

	for i in text.length():
		if not is_typing:
			label.visible_characters = text.length()
			break

		label.visible_characters += 1

		if text[i] != " ":
			sfx.play()

		await get_tree().create_timer(0.03).timeout

	is_typing = false
	typing_finished.emit()
