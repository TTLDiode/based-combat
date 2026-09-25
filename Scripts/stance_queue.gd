class_name StanceQueue
extends HBoxContainer

# Pure display widget. Stance state lives in PlayerState.stances (StanceState);
# BattleMenu calls display() whenever the model changes.

# ── Assets (drag textures here in the Inspector) ────
@export var sovereign_icon:   Texture2D  ## 32×32 px — crown / shield icon
@export var ambassador_icon:  Texture2D  ## 32×32 px — dove / scroll icon
@export var executioner_icon: Texture2D  ## 32×32 px — axe / skull icon

@onready var pill_primary   = $PillPrimary
@onready var pill_secondary = $PillSecondary
@onready var pill_queued    = $PillQueued

func _ready() -> void:
	pill_queued.visible = false

func display(primary: String, secondary: String) -> void:
	pill_primary.set_stance(primary, "primary", _get_icon(primary))
	pill_secondary.set_stance(secondary, "secondary", _get_icon(secondary))

# ── Internal ────────────────────────────────────────
func _get_icon(stance: String) -> Texture2D:
	match stance:
		"sovereign":   return sovereign_icon
		"ambassador":  return ambassador_icon
		"executioner": return executioner_icon
	return null
