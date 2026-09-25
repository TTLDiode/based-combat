class_name PlayerPanel
extends Control

@onready var _bar:            TextureProgressBar = $Panel/VBoxContainer/PrincessStats/VBoxContainer/ProgressBar
@onready var _hp_label:       Label              = $Panel/VBoxContainer/PrincessStats/VBoxContainer/HealthValue
@onready var _crest_container: HBoxContainer     = $Panel/VBoxContainer/CrestContainer

var _crest_pips: Array[TextureRect] = []
var _max_hp: float = 100.0

func _ready() -> void:
	_build_crest_pips()
	_bar.value_changed.connect(_on_bar_value_changed)

# ── HP ─────────────────────────────────────────────
func set_hp(current: float, max_hp: float) -> void:
	_max_hp        = max_hp
	_bar.max_value = max_hp
	_bar.value     = current
	# label updated via value_changed signal

func _on_bar_value_changed(value: float) -> void:
	_hp_label.text = "%d / %d" % [int(value), int(_max_hp)]

# ── Crest ──────────────────────────────────────────
# Display only — the Crest count lives in PlayerState.
func set_crest(amount: int) -> void:
	for i in range(_crest_pips.size()):
		_crest_pips[i].modulate = Color(1, 1, 1, 1) if i < amount else Color(1, 1, 1, 0.25)

# ── Internal ───────────────────────────────────────
func _build_crest_pips() -> void:
	# Clear the placeholder node the scene already has in CrestContainer.
	for child in _crest_container.get_children():
		child.queue_free()

	var icon: Texture2D = load("res://Assets/crest_icon.png")
	for i in range(PlayerState.MAX_CREST):
		var pip := TextureRect.new()
		pip.texture                = icon
		pip.stretch_mode           = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.custom_minimum_size    = Vector2(32, 32)
		pip.modulate               = Color(1, 1, 1, 0.25)  # start empty
		_crest_container.add_child(pip)
		_crest_pips.append(pip)
