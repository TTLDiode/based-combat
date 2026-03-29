class_name EnemyController
extends Node2D

@export var data: EnemyData
@export var morale_profile: MoraleProfile
@export var intent_set: IntentSet
@export var action_library: ActionLibrary
@export var visual_loadout: VisualLoadout
@export var kill_screen: KillScreen
@export var intent_display: IntentDisplay
@export var loot_table: LootTable

var current_hp: float
var current_morale: float
var current_intent: EnemyAction

func _ready() -> void:
	current_hp = data.max_hp
	current_morale = morale_profile.max_morale
	visual_loadout.apply_to(get_node("AnimatedSprite2D"))
	select_intent()

func select_intent() -> void:
	# Picks from intent_set weighted pool, modified by current morale state
	current_intent = intent_set.roll(current_morale, morale_profile)
	IntentIconSprite.texture = intent_display.get_icon_for(
		current_intent, PlayerStats.wit
	)

func take_damage(amount: float) -> void:
	current_hp -= amount
	if current_hp <= 0:
		die()

func take_morale_damage(amount: float) -> void:
	current_morale -= amount
	_check_morale_thresholds()

func _check_morale_thresholds() -> void:
	var pct = current_morale / morale_profile.max_morale
	if pct <= 0.0:
		CombatEventBus.emit_signal("enemy_morale_broken", self)
	elif pct <= 0.25:
		CombatEventBus.emit_signal("enemy_morale_critical", self)
	# etc.

func die() -> void:
	CombatEventBus.emit_signal("enemy_died", self, kill_screen, loot_table)
