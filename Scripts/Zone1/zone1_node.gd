class_name Zone1Node
extends Node2D

@export var node_id: String = ""

func complete_node() -> void:
	GameState.current_node["id"] = node_id
	get_tree().change_scene_to_file("res://Scenes/memoir.tscn")

func fail_node() -> void:
	GameState.current_node["id"] = node_id
	get_tree().change_scene_to_file("res://Scenes/game_over_screen.tscn")

func screen_shake(intensity: float = 6.0, duration: float = 0.35) -> void:
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var tw := create_tween()
	var steps: int = int(duration / 0.04)
	for i in steps:
		var d := 1.0 - float(i) / float(steps)
		tw.tween_property(cam, "offset", Vector2(randf_range(-intensity, intensity) * d, randf_range(-intensity, intensity) * d), 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)
