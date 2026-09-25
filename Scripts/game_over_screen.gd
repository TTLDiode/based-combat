class_name GameOverScreen
extends CanvasLayer

@onready var restart_btn  = $Center/VBox/RestartBtn
# MenuBtn may not exist in the scene yet — wire it when added in the editor
@onready var menu_btn     = get_node_or_null("Center/VBox/MenuBtn")

var _sfx_click: AudioStreamPlayer

func _ready() -> void:
	layer = 10
	_sfx_click = AudioStreamPlayer.new()
	_sfx_click.stream   = load("res://Assets/sounds/button_click.mp3")
	_sfx_click.volume_db = -10
	add_child(_sfx_click)

	restart_btn.pressed.connect(_on_retry)
	if is_instance_valid(menu_btn):
		menu_btn.pressed.connect(_on_main_menu)

func _on_retry() -> void:
	_sfx_click.play()
	await get_tree().create_timer(0.1).timeout
	# Node scripts set current_node["id"] via Zone1Node.fail_node() before routing here
	var node_id: String = GameState.current_node.get("id", "")
	var path := "res://Scenes/Zone1/%s.tscn" % node_id
	if node_id == "" or not ResourceLoader.exists(path):
		path = "res://Scenes/Zone1/zone_1.tscn"
	get_tree().change_scene_to_file(path)

func _on_main_menu() -> void:
	_sfx_click.play()
	await get_tree().create_timer(0.1).timeout
	GameState.current_node = {}
	get_tree().change_scene_to_file("res://Scenes/title_screen.tscn")
