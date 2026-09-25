class_name MoraleBreakSystem
extends Node

# ── Dependencies (injected by node script) ────────
var combat_panel

# ── Entry point ────────────────────────────────────
# Drains the pending array in-place (pops from front).
# Chain breaks discovered during execution are handled automatically
# because new entries get appended to the same array.
func handle_pending(pending: Array[EnemyController], active_enemies: Array[EnemyController]) -> void:
	while pending.size() > 0:
		if _all_dead(active_enemies):
			pending.clear()
			return
		# Untyped on purpose: the instance may have been freed since it broke,
		# and assigning a freed object to a typed var throws before any guard.
		var broken = pending.pop_front()
		if not is_instance_valid(broken):
			continue
		await _do_sequence(broken, active_enemies)

func _do_sequence(broken: EnemyController, active_enemies: Array[EnemyController]) -> void:
	var actions = broken.get_break_actions()
	if actions.is_empty():
		broken.die()
		return

	# Dramatic flash before handing control to the player
	var enemy_idx = active_enemies.find(broken)
	await combat_panel.flash_enemy_break(enemy_idx)

	combat_panel.enter_morale_break(actions)
	var tip: String = "%s breaks — ↑ / ↓ to choose their command, Enter to select." \
		% broken.definition.enemy_name
	combat_panel.set_tooltip(tip)

	var result         = await combat_panel.break_confirmed
	var chosen: EnemyAction = result[0]
	var target_idx: int     = result[1]

	combat_panel.exit_morale_break()
	_execute(chosen, target_idx, broken, active_enemies)

	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(broken):
		broken.die()

func _execute(action: EnemyAction, target_idx: int, source: EnemyController, active_enemies: Array[EnemyController]) -> void:
	var target = active_enemies[target_idx] if target_idx < active_enemies.size() else null
	if not is_instance_valid(target):
		combat_panel.set_tooltip("No valid target — command wasted.")
		return

	var msg = "Command seized — %s: %s" % [source.definition.enemy_name, action.action_name]
	if action.damage_value > 0.0:
		target.take_damage(action.damage_value)
		msg += " — %.0f dmg to %s!" % [action.damage_value, target.definition.enemy_name]
	if action.morale_damage > 0.0:
		target.take_morale_damage(action.morale_damage)
		msg += " (%.0f Morale)" % action.morale_damage
	combat_panel.set_tooltip(msg)

func _all_dead(active_enemies: Array[EnemyController]) -> bool:
	return active_enemies.all(func(e): return not is_instance_valid(e))
