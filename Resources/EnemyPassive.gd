class_name EnemyPassive
extends Resource

# trigger_stance: "sovereign" / "ambassador" / "executioner"
# effect:         "player_extra_damage"  — player takes value flat damage immediately
#                 "enemy_morale_regen"   — this enemy regains value morale
@export var trigger_stance: String = ""
@export var effect:         String = ""
@export var value:          float  = 0.0
@export var description:    String = ""
