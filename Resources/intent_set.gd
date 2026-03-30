class_name IntentSet
extends Resource

@export var entries: Array = []

func roll(current_morale: float, max_morale: float) -> EnemyAction:
	var morale_pct = current_morale / max_morale
	var valid = entries.filter(func(e): return morale_pct >= e.morale_threshold)
	var total_weight = valid.reduce(func(acc, e): return acc + e.base_weight, 0.0)
	var roll = randf() * total_weight
	for entry in valid:
		roll -= entry.base_weight
		if roll <= 0.0:
			return entry.action
	if valid.is_empty():
		return null
	return valid[-1].action
