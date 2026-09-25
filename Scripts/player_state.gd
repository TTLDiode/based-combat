class_name PlayerState
extends RefCounted

signal hp_changed(current: float, maximum: float)
signal damage_taken(amount: float)
signal player_died
signal aegis_fired(stored: float)
signal crest_changed(current: int)

const BASE_HP:             float = 100.0
const BRACE_REDUCTION:     float = 0.50
const AMB_SOV_REDUCTION:   float = 0.30
const RETALIATE_DAMAGE:    float = 8.0
const BRACE_MORALE_PUNISH: float = 10.0
const MAX_CREST:           int   = 5

var hp: float = BASE_HP

# ── Stances & Crest ────────────────────────────────
# Authoritative combat model — the UI panels render these via signals.
var stances: StanceState = StanceState.new()
var crest:   int         = 0

# ── Turn buffs ─────────────────────────────────────
var bracing:             bool  = false
var brace_morale_punish: bool  = false
var brace_retaliates:    bool  = false
var ambassador_defense:  bool  = false
var royal_aegis_active:  bool  = false
var royal_aegis_stored:  float = 0.0

# ── Lifecycle ──────────────────────────────────────
func max_hp() -> float:
	return BASE_HP + GameState.resolve * 8.0

func reset() -> void:
	hp = max_hp()
	clear_all_buffs()
	crest = 0
	emit_signal("hp_changed", hp, max_hp())
	emit_signal("crest_changed", crest)

func take_damage(amount: float) -> void:
	hp = max(0.0, hp - amount)
	emit_signal("damage_taken", amount)
	emit_signal("hp_changed", hp, max_hp())
	if hp <= 0.0:
		emit_signal("player_died")

func heal(amount: float) -> void:
	hp = min(max_hp(), hp + amount)
	emit_signal("hp_changed", hp, max_hp())

# ── Crest ──────────────────────────────────────────
func add_crest(amount: int) -> void:
	crest = clampi(crest + amount, 0, MAX_CREST)
	emit_signal("crest_changed", crest)

func spend_crest(amount: int) -> bool:
	if crest < amount:
		return false
	crest -= amount
	emit_signal("crest_changed", crest)
	return true

# ── Damage reduction ───────────────────────────────
# Returns final damage after all reductions and side effects.
# Returns 0.0 and emits aegis_fired if Royal Aegis blocked the hit.
func apply_incoming(raw: float, attacker: EnemyController) -> float:
	if royal_aegis_active:
		royal_aegis_active = false
		royal_aegis_stored = raw
		emit_signal("aegis_fired", raw)
		return 0.0

	var dmg = raw
	if bracing:            dmg *= (1.0 - BRACE_REDUCTION)
	if ambassador_defense: dmg *= (1.0 - AMB_SOV_REDUCTION)
	if GameState.poise > 0: dmg *= (1.0 - GameState.poise * 0.04)

	if brace_morale_punish and is_instance_valid(attacker):
		attacker.take_morale_damage(BRACE_MORALE_PUNISH)
	if brace_retaliates and is_instance_valid(attacker):
		attacker.take_damage(RETALIATE_DAMAGE)

	return dmg

# ── Buff cleanup ───────────────────────────────────
# Call after every enemy-turn sequence.
func clear_turn_buffs() -> void:
	bracing             = false
	brace_morale_punish = false
	brace_retaliates    = false
	ambassador_defense  = false

func clear_all_buffs() -> void:
	bracing             = false
	brace_morale_punish = false
	brace_retaliates    = false
	ambassador_defense  = false
	royal_aegis_active  = false
	royal_aegis_stored  = 0.0
