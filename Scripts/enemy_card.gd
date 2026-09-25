class_name EnemyCard
extends PanelContainer

signal card_clicked(index: int)

@onready var name_label   = $VBox/NameRow/NameLabel
@onready var tier_badge   = $VBox/NameRow/TierBadge
@onready var hp_bar       = $VBox/HPBar
@onready var morale_bar   = $VBox/MoraleBar
@onready var intent_label = $VBox/IntentRow/IntentLabel

var enemy_name: String = ""
var is_dead: bool = false
var _index: int = -1

# ── Intent display state ─────────────────────────────
var _last_action:      EnemyAction = null
var _last_wit:         int         = 0
var _executioner_mode: bool        = false
var _is_broken:        bool        = false

# ── Animation state ──────────────────────────────────
var _hp_tween:     Tween
var _morale_tween: Tween

const TIER_COLORS = {
	"grunt": Color(0.6, 0.6, 0.6),
	"elite": Color(0.9, 0.7, 0.2),
	"boss":  Color(0.85, 0.2, 0.2),
}

# ── Frame palette ────────────────────────────────────
# Enemies guard the burning world the Princess hunts through, so they belong
# to the warm (ember) side of the cold-hunter / warm-hunted axis. An idle
# enemy SMOLDERS (dim ember frame); a targeted one FLARES (bright ember + warm
# glow) — desire flares when it is attended to. The break state alone goes cold
# amethyst: the Princess's control has overtaken the fire.
const CARD_BG:        Color = Color(0.10, 0.055, 0.045, 0.93)  # char / banked coals
const FRAME_SMOLDER:  Color = Color(0.52, 0.26, 0.11)           # idle ember edge
const FRAME_FLARE:    Color = Color(0.96, 0.56, 0.16)           # targeted ember edge
const GLOW_SMOLDER:   Color = Color(0.70, 0.30, 0.08, 0.20)
const GLOW_FLARE:     Color = Color(0.95, 0.45, 0.10, 0.50)

# ── Bar palette ──────────────────────────────────────
# HP is a constant crimson — it reads as blood, and only its length matters.
# Morale runs a cool ramp toward the amethyst of the break state, so the bar's
# hue is a warning about the break it predicts. The two never share a hue.
const HP_FILL:  Color = Color(0.72, 0.16, 0.16)
const HP_TRACK: Color = Color(0.12, 0.04, 0.05, 0.9)

const MORALE_TRACK:  Color = Color(0.06, 0.06, 0.11, 0.9)
const MORALE_STEADY: Color = Color(0.45, 0.55, 0.72)  # >50% — composed
const MORALE_SHAKEN: Color = Color(0.62, 0.40, 0.86)  # 25–50% — cracking
const MORALE_FAILING: Color = Color(0.86, 0.28, 0.95)  # <25% — about to break
const MORALE_BROKEN: Color = Color(0.55, 0.10, 0.75)  # 0% — broken

func setup(definition: EnemyDefinition, index: int) -> void:
	_index = index
	enemy_name = definition.enemy_name
	name_label.text = definition.enemy_name
	tier_badge.text = definition.tier.to_upper()
	tier_badge.modulate = TIER_COLORS.get(definition.tier, Color.WHITE)
	hp_bar.max_value = definition.max_hp
	hp_bar.value = definition.max_hp
	morale_bar.max_value = definition.max_morale
	morale_bar.value = definition.max_morale
	_style_bar(hp_bar, HP_FILL, HP_TRACK)
	_style_bar(morale_bar, MORALE_STEADY, MORALE_TRACK)
	_set_default_style()

func update_hp(current: float, _maximum: float) -> void:
	var damaged = current < hp_bar.value
	if _hp_tween:
		_hp_tween.kill()
	_hp_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_hp_tween.tween_property(hp_bar, "value", current, 0.3)
	if damaged:
		_flash(Color(1.8, 0.25, 0.25), 0.06, Color.WHITE, 0.22)

func update_morale(current: float, maximum: float) -> void:
	var damaged = current < morale_bar.value
	if _morale_tween:
		_morale_tween.kill()
	_morale_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_morale_tween.tween_property(morale_bar, "value", current, 0.35)
	var pct = current / maximum if maximum > 0.0 else 0.0
	_refresh_morale_color(pct)
	if current <= 0.0:
		set_broken()
	elif damaged:
		_flash(Color(1.35, 0.9, 1.7), 0.06, Color.WHITE, 0.28)

func update_intent(action: EnemyAction, player_wit: int) -> void:
	_last_action = action
	_last_wit    = player_wit
	_apply_intent_display()

# Called by BattleMenu whenever primary stance changes.
func set_executioner_mode(obscured: bool) -> void:
	_executioner_mode = obscured
	_apply_intent_display()

func _apply_intent_display() -> void:
	if _is_broken:
		return  # set_broken() owns the label while broken
	if _executioner_mode:
		intent_label.text    = "???"
		intent_label.modulate = Color(0.75, 0.25, 0.25, 0.85)
		return
	intent_label.modulate = Color.WHITE
	if _last_action == null:
		intent_label.text = "—"
		return
	if _last_wit >= 3:
		if _last_action.damage_value > 0.0:
			intent_label.text = "%s  ~%.0f dmg" % [_last_action.action_name, _last_action.damage_value]
		else:
			intent_label.text = _last_action.action_name
	else:
		intent_label.text = _last_action.damage_preview_text if _last_action.damage_preview_text != "" \
			else "Preparing something…"

func set_targeted(is_targeted: bool) -> void:
	if is_targeted:
		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(3)
		style.set_border_width_all(2)
		style.bg_color     = CARD_BG
		style.border_color = FRAME_FLARE            # the ember flares — marked prey
		style.shadow_color = GLOW_FLARE
		style.shadow_size  = 10
		style.content_margin_left = 8
		style.content_margin_right = 8
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		add_theme_stylebox_override("panel", style)
		pivot_offset = size / 2.0
		scale = Vector2(0.94, 0.94)
		var tw = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(self, "scale", Vector2.ONE, 0.2)
	else:
		_set_default_style()
		scale = Vector2.ONE

# Called by the node script when this card's enemy dies. `is_dead` is set
# immediately so the target cursor skips the card on the very next input,
# then the card dismisses itself and frees.
#
# Callers must not keep an unguarded reference — check is_instance_valid()
# before touching a card that may have died.
const DISMISS_DELAY:    float = 0.35  # let the enemy's death animation start
const DISMISS_DURATION: float = 0.30

func mark_dead() -> void:
	if is_dead:
		return
	is_dead = true
	_is_broken = false
	intent_label.text = "—"

	# Stop bar tweens — they'd fight the dismissal and keep the card alive.
	if _hp_tween:
		_hp_tween.kill()
	if _morale_tween:
		_morale_tween.kill()

	# Not clickable while it fades out.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	pivot_offset = size / 2.0
	var tw := create_tween().set_parallel(false)
	tw.tween_property(self, "modulate", Color(0.45, 0.45, 0.45, 0.65), 0.12)
	tw.tween_interval(DISMISS_DELAY)

	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, DISMISS_DURATION) \
		.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector2(0.86, 0.86), DISMISS_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	tw.chain().tween_callback(queue_free)

func set_broken() -> void:
	_is_broken = true
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(3)
	style.set_border_width_all(1)
	style.bg_color     = Color(0.08, 0.04, 0.16, 0.95)  # deep amethyst glass
	style.border_color = Color(0.55, 0.10, 0.75)
	style.shadow_color = Color(0.50, 0.10, 0.75, 0.45)
	style.shadow_size  = 8
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)
	intent_label.text = "Awaiting command"
	_set_fill(morale_bar, MORALE_BROKEN)
	# Dramatic purple flash
	_flash(Color(1.8, 0.4, 2.5), 0.08, Color.WHITE, 0.5)
	# Brief scale pop
	pivot_offset = size / 2.0
	var tw = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	scale = Vector2(1.15, 1.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.4)

func _set_default_style() -> void:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(3)
	style.set_border_width_all(1)
	style.bg_color     = CARD_BG                 # banked coals
	style.border_color = FRAME_SMOLDER           # idle ember edge — lifts off the dark
	style.shadow_color = GLOW_SMOLDER            # faint warmth tethers the card
	style.shadow_size  = 5
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)

func _flash(to_col: Color, to_dur: float, back_col: Color, back_dur: float) -> void:
	var tw = create_tween().set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate", to_col, to_dur)
	tw.tween_property(self, "modulate", back_col, back_dur)

func _refresh_morale_color(pct: float) -> void:
	if pct > 0.5:
		_set_fill(morale_bar, MORALE_STEADY)
	elif pct > 0.25:
		_set_fill(morale_bar, MORALE_SHAKEN)
	else:
		_set_fill(morale_bar, MORALE_FAILING)

# ── Bar styling ──────────────────────────────────────
# Fill and track are separate styleboxes so the card's modulate stays free
# for damage/break flashes.
func _style_bar(bar: ProgressBar, fill_col: Color, track_col: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = track_col
	track.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", track)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)

func _set_fill(bar: ProgressBar, col: Color) -> void:
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill != null:
		fill.bg_color = col

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		emit_signal("card_clicked", _index)
