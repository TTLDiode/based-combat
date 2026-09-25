extends Node2D

@onready var new_game_btn = $UI/Center/VBox/NewGameBtn
@onready var exit_btn     = $UI/Center/VBox/ExitBtn
@onready var titanim      = $BG/AnimationPlayer

var _sfx_hover: AudioStreamPlayer
var _sfx_click: AudioStreamPlayer

func _ready() -> void:
	_sfx_hover = AudioStreamPlayer.new()
	_sfx_click = AudioStreamPlayer.new()
	_sfx_hover.stream = load("res://Assets/sounds/button_hover.mp3")
	_sfx_click.stream = load("res://Assets/sounds/button_click.mp3")
	add_child(_sfx_hover)
	add_child(_sfx_click)
	_sfx_click.volume_db = -10
	_sfx_hover.volume_db = -10
	new_game_btn.pressed.connect(_on_new_game)
	exit_btn.pressed.connect(func():
		_sfx_click.play()
		await _sfx_click.finished
		get_tree().quit()
	)
	titanim.play("default")
	_style_button(new_game_btn)
	_style_button(exit_btn)

func _on_new_game() -> void:
	_sfx_click.play()
	await _fade_out()
	get_tree().change_scene_to_file("res://Scenes/intro.tscn")

func _fade_out() -> void:
	var canvas = CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(overlay)
	var tw = create_tween().set_ease(Tween.EASE_IN)
	tw.tween_property(overlay, "color:a", 1.0, 0.6)
	await tw.finished

func _style_button(btn: Button) -> void:
	var font = load("res://Assets/Fonts/super-cursed-font/SuperCursed-E40Vz.ttf")

	# Strip all backgrounds
	var empty = StyleBoxEmpty.new()
	for state in ["normal", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state, empty)

	# Hover: transparent background + 1px gold underline
	var hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color.TRANSPARENT
	hover_style.set_border_width_all(0)
	hover_style.border_width_bottom = 1
	hover_style.border_color = Color(0.85, 0.65, 0.10, 1.0)
	btn.add_theme_stylebox_override("hover", hover_style)

	# Font
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 52)

	# Colors
	btn.add_theme_color_override("font_color",         Color(0.52, 0.45, 0.35, 1.0))
	btn.add_theme_color_override("font_hover_color",   Color(0.85, 0.65, 0.10, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.00, 0.80, 0.20, 1.0))
	btn.add_theme_color_override("font_focus_color",   Color(0.52, 0.45, 0.35, 1.0))

	# Sound — hover only; click is handled per-button to avoid scene-change race
	btn.mouse_entered.connect(func(): _sfx_hover.play())
