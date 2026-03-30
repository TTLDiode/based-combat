class_name GameOverScreen
extends CanvasLayer

@onready var restart_btn = $Center/VBox/RestartBtn

func _ready() -> void:
	layer = 10
	visible = false
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())

func show_defeat() -> void:
	visible = true
