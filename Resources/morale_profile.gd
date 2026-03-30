class_name MoraleProfile
extends Resource

@export var max_morale: float = 100.0
@export var morale_regen_per_turn: float = 0.0
@export var threshold_75_behavior: String = "hesitate"
@export var threshold_50_behavior: String = "expose_intent"
@export var threshold_25_behavior: String = "erratic"
@export var is_morale_visible_by_default: bool = false
