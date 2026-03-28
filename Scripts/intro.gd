extends Node2D

@onready var p_arrow = $p_arrow
@onready var label = $Panel/Label
@onready var FadeOut = $ColorRect2/AnimationPlayer
func _ready() -> void:
	p_arrow.hide()

func _process(delta: float) -> void:
	if label.text == "She is a princess.":
		p_arrow.show()

func _on_node_dialogue_ended() -> void:
	FadeOut.play("FadeOut")
	await FadeOut.animation_finished
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
