class_name EnemyAction
extends Resource

@export var action_name: String = ""
@export var ap_cost: int = 1
@export var damage_value: float = 0.0
@export var morale_damage: float = 0.0
@export var vague_icon: Texture2D
@export var clear_icon: Texture2D
@export var damage_preview_text: String = ""
# Intent selection (absorbed from IntentEntry)
@export var base_weight:      float = 1.0
@export var morale_threshold: float = 0.0  # only rolls when morale% >= this
