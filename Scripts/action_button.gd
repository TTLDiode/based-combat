class_name ActionButton
extends Button

@export var action_id: String = ""
@export var key_hint: String  = ""

@onready var key_label  = $KeyHint
@onready var icon_node  = $VBox/Icon
@onready var name_label = $VBox/Name
@onready var cost_label = $VBox/Cost

func _ready() -> void:
	key_label.text = key_hint

func set_selected(is_selected: bool) -> void:
	if is_selected:
		add_theme_stylebox_override("normal", _selected_style())
	else:
		remove_theme_stylebox_override("normal")

func set_ability(ability: EnemyAction) -> void:
	name_label.text = ability.action_name
	cost_label.text = _cost_string(ability)

func set_on_cooldown(turns_remaining: int) -> void:
	disabled = turns_remaining > 0
	cost_label.text = "cd: %d" % turns_remaining if turns_remaining > 0 else ""

func _selected_style() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color     = Color(0.165, 0.125, 0.094)
	s.border_color = Color(0.788, 0.659, 0.486)
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	return s

func _cost_string(ability: EnemyAction) -> String:
	if ability.ap_cost > 0:
		return "%d AP" % ability.ap_cost
	return "free"
