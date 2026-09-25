extends Node2D

const NODE_SCENES: Dictionary = {
	"1-1": "res://Scenes/Zone1/1-1.tscn",
	"1-2": "res://Scenes/Zone1/1-2.tscn",
	"1-3": "res://Scenes/Zone1/1-3.tscn",
	"1-4": "res://Scenes/Zone1/1-4.tscn",
	"1-5": "res://Scenes/Zone1/1-5.tscn",
}
const NODE_ORDER: Array[String] = ["1-1", "1-2", "1-3", "1-4", "1-5"]

func _ready() -> void:
	_connect_node_buttons()

func _connect_node_buttons() -> void:
	for id in NODE_ORDER:
		var btn := get_node_or_null(id) as Button
		if btn == null:
			continue
		btn.disabled = id not in GameState.unlocked_nodes
		var captured := id
		btn.pressed.connect(func(): _on_node_pressed(captured))

func _on_node_pressed(id: String) -> void:
	var path: String = NODE_SCENES.get(id, "")
	if path == "":
		return
	get_tree().change_scene_to_file(path)
