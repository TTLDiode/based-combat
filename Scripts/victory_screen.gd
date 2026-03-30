class_name VictoryScreen
extends CanvasLayer

@onready var epitaph_label = $Center/VBox/EpitaphLabel
@onready var restart_btn   = $Center/VBox/RestartBtn

func _ready() -> void:
	layer = 10
	visible = false
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())

func show_victory(epitaph: String) -> void:
	visible = true
	epitaph_label.text = "\"%s\"" % epitaph if epitaph != "" else ""
