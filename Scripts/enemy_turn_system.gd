class_name EnemyTurnSystem
extends Node

# ── Dependencies (set via init()) ─────────────────
var player_state: PlayerState
var combat_panel

const ERRATIC_MISS_CHANCE: float = 0.30

# Attack beat timing. Total is close to the old flat 0.8s pause, so pacing is
# unchanged — the time is just spent on motion instead of a dead wait.
const TELEGRAPH_TIME: float = 0.30
const IMPACT_TIME:    float = 0.10
const RECOVER_TIME:   float = 0.45

var _aegis_blocked_this_hit: bool = false

func init(ps: PlayerState, cp) -> void:
	player_state = ps
	combat_panel = cp
	player_state.aegis_fired.connect(_on_aegis_fired)

func _on_aegis_fired(stored: float) -> void:
	_aegis_blocked_this_hit = true
	combat_panel.set_tooltip("Royal Aegis — hit negated! %.0f stored as bonus." % stored)

# ── Main entry point ───────────────────────────────
# Returns true if the player died during this sequence.
func run(active_enemies: Array[EnemyController]) -> bool:
	combat_panel.set_player_active(false)

	for enemy in active_enemies:
		# is_dying enemies are still in the tree playing their death animation.
		if not is_instance_valid(enemy) or enemy.is_broken or enemy.is_dying:
			continue

		if enemy.is_hesitating:
			enemy.is_hesitating = false
			combat_panel.set_tooltip("%s hesitates — loses their action." % enemy.definition.enemy_name)
			await get_tree().create_timer(0.8).timeout
			continue

		combat_panel.set_tooltip("%s acts…" % enemy.definition.enemy_name)

		if enemy.current_intent != null:
			_aegis_blocked_this_hit = false

			# Wind up, then commit — damage resolves on the lunge's impact
			# frame so the number and the motion land together.
			enemy.play_telegraph()
			await get_tree().create_timer(TELEGRAPH_TIME).timeout
			enemy.play_attack()
			await get_tree().create_timer(IMPACT_TIME).timeout

			if enemy.is_erratic and randf() < ERRATIC_MISS_CHANCE:
				combat_panel.set_tooltip("%s fumbles — attack misses!" % enemy.definition.enemy_name)
			else:
				var raw   = enemy.current_intent.damage_value
				var dealt = player_state.apply_incoming(raw, enemy)
				# aegis_fired signal already set tooltip if it blocked
				if not _aegis_blocked_this_hit and dealt > 0.0:
					player_state.take_damage(dealt)
					if player_state.hp <= 0.0:
						player_state.clear_turn_buffs()
						return true  # signal caller: player died

		await get_tree().create_timer(RECOVER_TIME).timeout

	for enemy in active_enemies:
		if is_instance_valid(enemy) and not enemy.is_broken and not enemy.is_dying:
			enemy.tick_morale_regen()

	player_state.clear_turn_buffs()
	return false
