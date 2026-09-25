class_name EnemyDefinition
extends Resource

# ── Identity ───────────────────────────────────────
@export var enemy_name:    String = ""
@export var tier:          String = "grunt"  # grunt / elite / boss

# ── Stats ──────────────────────────────────────────
@export var max_hp:    float = 50.0

# ── Morale ─────────────────────────────────────────
@export var max_morale:             float = 50.0
@export var morale_regen_per_turn:  float = 0.0

# ── Moveset ────────────────────────────────────────
# Each EnemyAction carries its own base_weight and morale_threshold
@export var actions: Array = []

# ── Dialogue ───────────────────────────────────────
# Keys: "battle_start", "threshold_75", "threshold_50", "threshold_25"
@export var dialogue_lines: Dictionary = {}

# ── Passives ───────────────────────────────────────
@export var passives: Array = []

# ── Intent selection ───────────────────────────────
func roll_intent(current_morale: float) -> EnemyAction:
	var morale_pct = current_morale / max_morale if max_morale > 0.0 else 0.0
	var valid = actions.filter(func(a): return morale_pct >= a.morale_threshold)
	if valid.is_empty():
		return null
	var total_weight = valid.reduce(func(acc, a): return acc + a.base_weight, 0.0)
	var roll = randf() * total_weight
	for action in valid:
		roll -= action.base_weight
		if roll <= 0.0:
			return action
	return valid[-1]
