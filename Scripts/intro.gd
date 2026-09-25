extends Node2D

@onready var p_arrow  = $p_arrow
@onready var label    = $DialoguePanel/Label
@onready var FadeOut  = $ColorRect2/AnimationPlayer
@onready var dialogue = $Node
@onready var bg = $bg

var _music: AudioStreamPlayer

func _ready() -> void:
	bg.play("default")
	p_arrow.hide()

	_music = AudioStreamPlayer.new()
	_music.stream   = load("res://Assets/sounds/TheJourney.mp3")
	_music.volume_db = -40.0
	add_child(_music)
	_music.play()
	var tw = create_tween()
	tw.tween_property(_music, "volume_db", 0.0, 2.0)

func _process(_delta: float) -> void:
	if label.text == "Inside the castle is The Princess.":
		p_arrow.show()
		$Princess.show()
		$TextureRect.show()

func _on_node_dialogue_ended() -> void:
	
	var tw = create_tween()
	tw.tween_property(_music, "volume_db", -40.0, 1.2)
	FadeOut.play("FadeOut")
	await FadeOut.animation_finished
	get_tree().change_scene_to_file("res://Scenes/Zone1/zone_1.tscn")
