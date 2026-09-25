class_name StancePill
extends PanelContainer

@onready var icon       = $VBox/Icon
@onready var name_label = $VBox/NameLabel

const STANCE_NAMES = {
	"sovereign":   "Sovereign",
	"ambassador":  "Ambassador",
	"executioner": "Executioner",
}

func set_stance(stance: String, role: String, icon_tex: Texture2D = null) -> void:
	name_label.text = STANCE_NAMES.get(stance, stance)
	if icon_tex:
		icon.texture = icon_tex
	
