class_name EnemyController
extends Node2D

# ── Definition (set in per-enemy scene via Inspector) ──
@export var definition: EnemyDefinition

# ── Signals ──────────────────────────────────────────
signal hp_changed(current: float, maximum: float)
signal morale_changed(current: float, maximum: float)
signal intent_selected(action: EnemyAction)
signal threshold_crossed(threshold_pct: int)  # emits 75, 50, or 25
signal morale_broken
signal died

# ── Runtime state ────────────────────────────────────
var current_hp:     float
var current_morale: float
var current_intent: EnemyAction

var morale_damage_multiplier: float = 1.0  # set by Fracture ability

# ── Morale state flags ────────────────────────────────
var is_hesitating: bool  = false  # 75% — loses next action
var intent_exposed: bool = false  # 50% — full intent visible regardless of Wit
var is_erratic: bool     = false  # 25% — 30% chance to miss each attack
var is_broken: bool      = false  # 0%  — player seizes control, then dies

var _threshold_75_hit: bool = false
var _threshold_50_hit: bool = false
var _threshold_25_hit: bool = false

# True from the moment HP hits 0 until the node is freed. The node outlives
# its own death so the animation can play, so every "is this enemy still in
# the fight?" check must consult this, not just is_instance_valid().
var is_dying: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var juice: EnemyJuice

# ── Lifecycle ────────────────────────────────────────
func _ready() -> void:
	current_hp     = definition.max_hp
	current_morale = definition.max_morale
	sprite.play("default")
	_cache_card_anchor()
	juice = EnemyJuice.new(sprite)
	juice.start_idle()
	select_intent()


# ── Card anchor ──────────────────────────────────────
# Global point just above the sprite's visual top, where this enemy's card
# should sit. Derived from the sprite's own bounds because per-enemy scenes
# use different local offsets and scales (GateWarden's sprite is offset and
# 2x; BarracksCohort's sits at origin and the root is scaled instead).
#
# Cached before EnemyJuice starts animating, so the card anchors to the rest
# pose and stays put while the sprite bobs and lunges.
const CARD_GAP: float = 28.0

var _card_anchor: Vector2 = Vector2.ZERO

func _cache_card_anchor() -> void:
	var half_height: float = 128.0  # fallback: half a 256px frame
	var frames := sprite.sprite_frames
	if frames != null and frames.has_animation("default") and frames.get_frame_count("default") > 0:
		var tex := frames.get_frame_texture("default", 0)
		if tex != null:
			half_height = tex.get_size().y * 0.5

	# AnimatedSprite2D is centred by default, so global_position is the middle.
	var top_y: float = sprite.global_position.y - half_height * abs(sprite.global_scale.y)
	_card_anchor = Vector2(sprite.global_position.x, top_y - CARD_GAP)


func get_card_anchor() -> Vector2:
	return _card_anchor

# ── Intent ───────────────────────────────────────────
func select_intent() -> void:
	if is_broken:
		return
	current_intent = definition.roll_intent(current_morale)
	if current_intent != null:
		emit_signal("intent_selected", current_intent)

# ── Damage ───────────────────────────────────────────
func take_damage(amount: float) -> void:
	if current_hp <= 0.0:
		return
	current_hp = max(0.0, current_hp - amount)
	emit_signal("hp_changed", current_hp, definition.max_hp)
	if current_hp <= 0.0:
		die()
	elif juice != null:
		juice.hit()

func take_morale_damage(amount: float) -> void:
	# A dead enemy can't break — side-effect morale damage on a killing
	# blow (e.g. Manipulator strike) must not queue a break sequence.
	if is_broken or current_hp <= 0.0:
		return
	current_morale = max(0.0, current_morale - amount * morale_damage_multiplier)
	emit_signal("morale_changed", current_morale, definition.max_morale)
	if juice != null:
		juice.set_morale_pct(current_morale / definition.max_morale)
	_check_morale_thresholds()

# ── Morale thresholds ─────────────────────────────────
func _check_morale_thresholds() -> void:
	var pct = current_morale / definition.max_morale

	# Each crossing shudders harder than the last, so the slide toward BREAK
	# is legible without reading the morale bar.
	if not _threshold_75_hit and pct <= 0.75:
		_threshold_75_hit = true
		is_hesitating = true
		_stagger(0.6)
		emit_signal("threshold_crossed", 75)

	if not _threshold_50_hit and pct <= 0.50:
		_threshold_50_hit = true
		intent_exposed = true
		_stagger(1.0)
		emit_signal("threshold_crossed", 50)

	if not _threshold_25_hit and pct <= 0.25:
		_threshold_25_hit = true
		is_erratic = true
		_stagger(1.5)
		emit_signal("threshold_crossed", 25)

	if not is_broken and pct <= 0.0:
		is_broken = true
		if juice != null:
			juice.stagger(2.0)
			juice.set_morale_pct(0.0)
		emit_signal("morale_broken")


func _stagger(intensity: float) -> void:
	if juice != null:
		juice.stagger(intensity)

# ── Break moveset ─────────────────────────────────────
func get_break_actions() -> Array:
	if definition == null or definition.actions.is_empty():
		return [current_intent] if current_intent != null else []
	var seen: Array   = []
	var result: Array = []
	for action in definition.actions:
		if action != null and action not in seen:
			seen.append(action)
			result.append(action)
	return result

# ── Morale regen ──────────────────────────────────────
func tick_morale_regen() -> void:
	if is_broken or definition.morale_regen_per_turn <= 0.0:
		return
	restore_morale(definition.morale_regen_per_turn)

func restore_morale(amount: float) -> void:
	if is_broken:
		return
	current_morale = min(definition.max_morale, current_morale + amount)
	emit_signal("morale_changed", current_morale, definition.max_morale)

# ── Death ────────────────────────────────────────────
func die() -> void:
	if is_dying:
		return
	is_dying = true

	# Emitted before the animation so combat logic resolves on the same frame
	# it always did — only the node's removal is deferred.
	emit_signal("died")

	if juice != null:
		await juice.play_death()
	queue_free()


# ── Attack animation ─────────────────────────────────
# Called by EnemyTurnSystem around the damage step. `dir` is the facing to
# move in: -1 toward a player on the left, 1 toward one on the right.
func play_telegraph(dir: float = -1.0) -> void:
	if juice != null and not is_dying:
		juice.telegraph(dir)


func play_attack(dir: float = -1.0) -> void:
	if juice != null and not is_dying:
		juice.lunge(dir)
