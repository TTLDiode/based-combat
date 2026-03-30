class_name EnemyController
extends Node2D

# ── Exports ─────────────────────────────────────────
@export var data: EnemyData
@export var morale_profile: MoraleProfile
@export var intent_set: IntentSet
# ActionLibrary, VisualLoadout, KillScreen, IntentDisplay
# removed until those resource scripts are created

# ── Signals ──────────────────────────────────────────
signal morale_changed(current: float, maximum: float)
signal intent_selected(action: EnemyAction)
signal died

# ── Runtime state ────────────────────────────────────
var current_hp: float
var current_morale: float
var current_intent: EnemyAction

@onready var sprite = $AnimatedSprite2D
# ── Lifecycle ────────────────────────────────────────
func _ready() -> void:
	current_hp = data.max_hp
	current_morale = morale_profile.max_morale
	select_intent()

# ── Intent ───────────────────────────────────────────
func select_intent() -> void:
	current_intent = intent_set.roll(current_morale, morale_profile.max_morale)
	if current_intent != null:
		emit_signal("intent_selected", current_intent)

func execute_intent() -> void:
	# CombatManager calls this on enemy turn
	# actual effect logic lives in CombatManager for now
	pass

# ── Damage ───────────────────────────────────────────
func take_damage(amount: float) -> void:
	current_hp = max(0.0, current_hp - amount)
	if current_hp <= 0.0:
		die()

func take_morale_damage(amount: float) -> void:
	current_morale = max(0.0, current_morale - amount)
	emit_signal("morale_changed", current_morale, morale_profile.max_morale)
	_check_morale_thresholds()

# ── Morale thresholds ────────────────────────────────
func _check_morale_thresholds() -> void:
	var pct = current_morale / morale_profile.max_morale
	if pct <= 0.0:
		emit_signal("died")  # morale death also triggers died for now
	elif pct <= 0.25:
		print("CRITICAL MORALE: ", data.enemy_name)
	elif pct <= 0.50:
		print("WAVERING: ", data.enemy_name)
	elif pct <= 0.75:
		print("HESITATING: ", data.enemy_name)

# ── Death ────────────────────────────────────────────
func die() -> void:
	emit_signal("died")
	queue_free()
