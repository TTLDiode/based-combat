class_name StancePill
extends PanelContainer

@onready var icon       = $VBox/Icon
@onready var name_label = $VBox/NameLabel

const STANCE_NAMES = {
	"sovereign":   "Sovereign",
	"ambassador":  "Ambassador",
	"executioner": "Executioner",
}

func set_stance(stance: String, role: String) -> void:
	name_label.text = STANCE_NAMES.get(stance, stance)
	_apply_role_style(role)

func _apply_role_style(role: String) -> void:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(5)
	style.set_border_width_all(1)

	match role:
		"primary":
			style.bg_color     = Color(0.165, 0.125, 0.094)
			style.border_color = Color(0.788, 0.659, 0.486)
			modulate.a         = 1.0
		"secondary":
			style.bg_color     = Color(0.118, 0.102, 0.078)
			style.border_color = Color(0.290, 0.235, 0.157)
			modulate.a         = 0.75
		"queued":
			style.bg_color     = Color(0.086, 0.067, 0.047)
			style.border_color = Color(0.180, 0.141, 0.086)
			modulate.a         = 0.4

	add_theme_stylebox_override("panel", style)
