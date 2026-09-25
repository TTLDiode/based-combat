class_name AbilitySystem
extends Node

signal crest_gained(amount: int)

# ── Dependencies (injected by node script) ────────
var player_state: PlayerState
var combat_panel

# ── Ability state ──────────────────────────────────
var _clean_cut_ready:  bool = false
var _edict_active:     bool = false
var _shortcut_active:  bool = false

# ── Chain tracking ─────────────────────────────────
var _chain_count:          int    = 0
var _last_rhythm_tag:      String = ""
var _free_basic_next_turn: bool   = false

# ── Cooldown tracking ──────────────────────────────
# Single source of truth for cooldowns — BattleMenu reads these for display.
# Index matches the 3 equip slots.
# 0  = ready
# >0 = turns remaining until ready
# -1 = once-per-battle exhausted
var _cooldowns: Array[int] = [0, 0, 0]

# ── Equipped abilities ─────────────────────────────
# Each entry is a Dictionary: { "id", "name", "stance_tag", "rhythm_tag", "stance_locked", "cooldown_max", "desc" }
var equipped: Array = [{}, {}, {}]

# ── Cooldown baseline by ability type ─────────────
const COOLDOWN_BY_TYPE: Dictionary = {
	"basic_stance": 2,
	"advanced":     3,
	"gambit":       4,
	"ultimate":     -1,  # once per battle — stored as -1 after use
}

# ── Constants ──────────────────────────────────────
const STRIKE_BASE_DMG:      float = 20.0
const ROYAL_AEGIS_MAX_MULT: float = 1.50
const UNSETTLE_MORALE_DMG:  float = 15.0
const UNSETTLE_BONUS_HP:    float = 15.0
const STRIKE_HEAL_RATIO:    float = 0.40
const STRIKE_MORALE_SIDE:   float = 10.0


# ══════════════════════════════════════════════════
#  LIFECYCLE
# ══════════════════════════════════════════════════

func reset() -> void:
	_clean_cut_ready      = false
	_edict_active         = false
	_shortcut_active      = false
	_chain_count          = 0
	_last_rhythm_tag      = ""
	_free_basic_next_turn = false
	_cooldowns            = [0, 0, 0]

# Call at the START of the player's turn to tick down cooldowns.
func tick_cooldowns() -> void:
	for i in _cooldowns.size():
		if _cooldowns[i] > 0:
			_cooldowns[i] -= 1
		# -1 (ultimate used) never ticks — stays exhausted for the battle.

# Call whenever an enemy dies; handles Clean Cut reward.
func on_enemy_killed() -> void:
	if _clean_cut_ready:
		_clean_cut_ready = false
		emit_signal("crest_gained", 1)
		combat_panel.set_tooltip("Clean Cut — kill rewarded 1 Crest!")


# ══════════════════════════════════════════════════
#  MISMATCH
# ══════════════════════════════════════════════════

# Returns "none" | "adjacent" | "opposite"
# "opposite" means the ability fails entirely (caller returns without executing).
static func get_mismatch(ability_stance: String, primary_stance: String) -> String:
	if ability_stance == "" or ability_stance == "none":
		return "none"
	if ability_stance == primary_stance:
		return "none"
	# Linear order: Sovereign(0) — Ambassador(1) — Executioner(2)
	# Distance 1 = adjacent (50% penalty), distance 2 = opposite (failure).
	const IDX := { "sovereign": 0, "ambassador": 1, "executioner": 2 }
	var a: int = IDX.get(ability_stance, -1)
	var b: int = IDX.get(primary_stance, -1)
	if a == -1 or b == -1:
		return "none"
	return "opposite" if abs(a - b) == 2 else "adjacent"


# ══════════════════════════════════════════════════
#  COOLDOWNS
# ══════════════════════════════════════════════════

func is_ready(slot: int) -> bool:
	return _cooldowns[slot] == 0

func get_cooldown_remaining(slot: int) -> int:
	return max(_cooldowns[slot], 0)

# Call this after an ability is successfully used.
func _apply_cooldown(slot: int) -> void:
	var ab: Dictionary = equipped[slot]
	# Prefer the explicit per-ability value (BattleMenu.ABILITY_POOL sets cooldown_max)
	var base: int = ab.get("cooldown_max", COOLDOWN_BY_TYPE.get(ab.get("type", "basic_stance"), 2))
	if base == -1:
		_cooldowns[slot] = -1  # exhausted for this battle
	else:
		_cooldowns[slot] = base

# Reduces a specific slot's cooldown by 1 (chain bonus, chain length 3).
func reduce_cooldown(slot: int, by: int = 1) -> void:
	if _cooldowns[slot] > 0:
		_cooldowns[slot] = max(0, _cooldowns[slot] - by)


# ══════════════════════════════════════════════════
#  PUBLIC DISPATCH
# ══════════════════════════════════════════════════

func execute_basic(primary: String, secondary: String, target: EnemyController) -> void:
	match primary:
		"sovereign":   _do_brace(secondary)
		"ambassador":  _do_unsettle(secondary, target)
		"executioner": _do_strike(secondary, target)

func execute_ability(id: String, target: EnemyController, mismatch: String = "none", slot: int = -1) -> void:
	# Opposite mismatch = ability fails entirely.
	if mismatch == "opposite":
		combat_panel.set_tooltip("Ability failed — opposite stance mismatch.")
		return

	var mult: float = 0.5 if mismatch == "adjacent" else 1.0
	var known := true
	match id:
		"edict_of_delay": _edict_of_delay(mult)
		"royal_aegis":    _royal_aegis(mult)
		"gaslight":       _gaslight(mult)
		"silver_tongue":  _silver_tongue(target, mult)
		"the_shortcut":   _the_shortcut(mult)
		"clean_cut":      _clean_cut()
		_:
			combat_panel.set_tooltip("Ability not yet implemented.")
			known = false

	if not known:
		return

	if slot >= 0:
		_apply_cooldown(slot)

	# Chain tracking — pull rhythm tag from the equipped slot.
	if slot >= 0:
		var rhythm_tag: String = equipped[slot].get("rhythm_tag", "")
		if rhythm_tag != "":
			_process_chain(rhythm_tag, slot)


# ══════════════════════════════════════════════════
#  CONSUME HELPERS
# ══════════════════════════════════════════════════

func consume_edict() -> bool:
	if _edict_active:
		_edict_active = false
		return true
	return false

func consume_shortcut() -> bool:
	if _shortcut_active:
		_shortcut_active = false
		return true
	return false

func consume_free_basic() -> bool:
	if _free_basic_next_turn:
		_free_basic_next_turn = false
		return true
	return false


# ══════════════════════════════════════════════════
#  BASIC ACTIONS
# ══════════════════════════════════════════════════

func _do_brace(secondary: String) -> void:
	player_state.bracing = true
	match secondary:
		"ambassador":
			player_state.brace_morale_punish = true
			combat_panel.set_tooltip("Brace [Counter-Control] — damage halved; attackers lose Morale.")
		"executioner":
			player_state.brace_retaliates = true
			combat_panel.set_tooltip("Brace [Iron Bulwark] — damage halved; auto-retaliate for 8.")
		_:
			combat_panel.set_tooltip("Brace — damage halved this turn.")

func _do_unsettle(secondary: String, target: EnemyController) -> void:
	var max_morale    = target.definition.max_morale
	var morale_before = target.current_morale
	target.take_morale_damage(UNSETTLE_MORALE_DMG)
	match secondary:
		"sovereign":
			player_state.ambassador_defense = true
			combat_panel.set_tooltip(
				"Unsettle [Fortress] — %s shaken; defense raised this turn." % target.definition.enemy_name
			)
		"executioner":
			if _morale_crossed_threshold(morale_before, target.current_morale, max_morale):
				target.take_damage(UNSETTLE_BONUS_HP)
				combat_panel.set_tooltip(
					"Unsettle [Burst] — threshold broken! +%.0f bonus HP damage!" % UNSETTLE_BONUS_HP
				)
			else:
				combat_panel.set_tooltip("Unsettle [Burst] — %s shaken." % target.definition.enemy_name)
		_:
			combat_panel.set_tooltip("Unsettle — %s loses Morale." % target.definition.enemy_name)

func _do_strike(secondary: String, target: EnemyController) -> void:
	var base  = STRIKE_BASE_DMG + GameState.fervor * 2.0
	var bonus = min(player_state.royal_aegis_stored, base * ROYAL_AEGIS_MAX_MULT)
	player_state.royal_aegis_stored = 0.0
	var total = base + bonus
	target.take_damage(total)
	match secondary:
		"sovereign":
			var heal = total * STRIKE_HEAL_RATIO
			player_state.heal(heal)
			combat_panel.set_tooltip(
				"Strike [Escape Hatch] — hit %.0f, healed %.0f." % [total, heal]
			)
		"ambassador":
			target.take_morale_damage(STRIKE_MORALE_SIDE)
			combat_panel.set_tooltip(
				"Strike [Manipulator] — %.0f dmg + %.0f Morale." % [total, STRIKE_MORALE_SIDE]
			)
		_:
			if bonus > 0.0:
				combat_panel.set_tooltip("Strike [Aegis released] — %.0f dmg (%.0f stored)." % [total, bonus])
			else:
				combat_panel.set_tooltip("Strike — hit %s for %.0f." % [target.definition.enemy_name, total])


# ══════════════════════════════════════════════════
#  SOVEREIGN ABILITIES
# ══════════════════════════════════════════════════

func _edict_of_delay(mult: float = 1.0) -> void:
	_edict_active = true
	if mult < 1.0:
		combat_panel.set_tooltip("Edict of Delay [mismatch] — next cycle postponed. 50%% penalty.")
	else:
		combat_panel.set_tooltip("Edict of Delay — the queue holds. Primary stance unchanged next turn.")

func _royal_aegis(mult: float = 1.0) -> void:
	player_state.royal_aegis_active = true
	if mult < 1.0:
		combat_panel.set_tooltip("Royal Aegis [mismatch] — next hit negated; cap reduced to 75%%.")
	else:
		combat_panel.set_tooltip("Royal Aegis — next hit negated; damage stored as Strike bonus.")


# ══════════════════════════════════════════════════
#  AMBASSADOR ABILITIES
# ══════════════════════════════════════════════════

func _gaslight(mult: float = 1.0) -> void:
	combat_panel.stance_queue.swap_secondary()
	combat_panel.refresh_display()
	var new_sec = combat_panel.stance_queue.get_secondary()
	var tag = "  [50%% mismatch]" if mult < 1.0 else ""
	combat_panel.set_tooltip("Gaslight%s — %s now Secondary. She shifts the ground." % [tag, new_sec.capitalize()])

func _silver_tongue(target: EnemyController, mult: float = 1.0) -> void:
	var dmg = target.definition.max_morale * 0.15 * mult
	target.take_morale_damage(dmg)
	var tag = "  [50%% mismatch]" if mult < 1.0 else ""
	combat_panel.set_tooltip("Silver Tongue%s — %s loses %.0f Morale." % [tag, target.definition.enemy_name, dmg])


# ══════════════════════════════════════════════════
#  EXECUTIONER ABILITIES
# ══════════════════════════════════════════════════

func _the_shortcut(mult: float = 1.0) -> void:
	combat_panel.stance_queue.cycle()
	combat_panel.refresh_display()
	_shortcut_active = true
	var new_primary = combat_panel.stance_queue.get_primary()
	var tag = "  [50%% mismatch]" if mult < 1.0 else ""
	combat_panel.set_tooltip(
		"The Shortcut%s — advanced to %s. Free basic action follows." % [tag, new_primary.capitalize()]
	)

func _clean_cut() -> void:
	_clean_cut_ready = true
	combat_panel.set_tooltip("Clean Cut — next kill restores 1 Crest.")


# ══════════════════════════════════════════════════
#  CHAIN PROCESSING
# ══════════════════════════════════════════════════

# Chain increments when the rhythm tag DIFFERS from the previous use.
# Repeating the same tag resets the chain (current use counts as 1).
func _process_chain(rhythm_tag: String, slot: int) -> void:
	if _last_rhythm_tag == "" or rhythm_tag != _last_rhythm_tag:
		_chain_count += 1
	else:
		_chain_count = 1
	_last_rhythm_tag = rhythm_tag

	if _chain_count >= 4:
		_free_basic_next_turn = true
		combat_panel.show_chain_feedback(_chain_count, rhythm_tag)
	elif _chain_count == 3:
		reduce_cooldown(slot)
		combat_panel.refresh_display()
		combat_panel.show_chain_feedback(3, rhythm_tag)
	elif _chain_count == 2:
		emit_signal("crest_gained", 1)
		combat_panel.show_chain_feedback(2, rhythm_tag)


# ══════════════════════════════════════════════════
#  UTILITY
# ══════════════════════════════════════════════════

func _morale_crossed_threshold(before: float, after: float, max_morale: float) -> bool:
	for t in [0.75, 0.50, 0.25]:
		if before > max_morale * t and after <= max_morale * t:
			return true
	return false
