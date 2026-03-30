class_name EnemyCard
extends PanelContainer

signal card_clicked(index: int)

@onready var name_label   = $VBox/NameRow/NameLabel
@onready var tier_badge   = $VBox/NameRow/TierBadge
@onready var hp_bar       = $VBox/HPBar
@onready var morale_bar   = $VBox/MoraleBar
@onready var intent_label = $VBox/IntentRow/IntentLabel

var enemy_name: String = ""
var _index: int = -1

const TIER_COLORS = {
	"grunt": Color(0.6, 0.6, 0.6),
	"elite": Color(0.9, 0.7, 0.2),
	"boss":  Color(0.85, 0.2, 0.2),
}

func setup(data: EnemyData, profile: MoraleProfile, index: int) -> void:
	_index = index
	enemy_name = data.enemy_name
	name_label.text = data.enemy_name
	tier_badge.text = data.tier.to_upper()
	tier_badge.modulate = TIER_COLORS.get(data.tier, Color.WHITE)
	hp_bar.max_value = data.max_hp
	hp_bar.value = data.max_hp
	morale_bar.max_value = profile.max_morale
	morale_bar.value = profile.max_morale
	_refresh_morale_color(1.0)
	_set_default_style()

func update_morale(current: float, maximum: float) -> void:
	morale_bar.value = current
	var pct = current / maximum if maximum > 0.0 else 0.0
	_refresh_morale_color(pct)
	if current <= 0.0:
		set_broken()

func update_intent(action: EnemyAction, player_wit: int) -> void:
	if action == null:
		intent_label.text = "—"
		return
	if player_wit >= 3:
		if action.damage_value > 0.0:
			intent_label.text = "%s  ~%.0f dmg" % [action.action_name, action.damage_value]
		else:
			intent_label.text = action.action_name
	else:
		intent_label.text = action.damage_preview_text if action.damage_preview_text != "" \
			else "Preparing something…"

func set_targeted(is_targeted: bool) -> void:
	if is_targeted:
		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.set_border_width_all(2)
		style.bg_color     = Color(0.15, 0.07, 0.07)
		style.border_color = Color(0.85, 0.2, 0.2)
		add_theme_stylebox_override("panel", style)
	else:
		_set_default_style()

func set_broken() -> void:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.set_border_width_all(2)
	style.bg_color     = Color(0.10, 0.06, 0.14)
	style.border_color = Color(0.55, 0.1, 0.75)
	add_theme_stylebox_override("panel", style)
	intent_label.text = "Awaiting command"
	morale_bar.modulate = Color(0.55, 0.1, 0.75)

func _set_default_style() -> void:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.set_border_width_all(1)
	style.bg_color     = Color(0.10, 0.08, 0.06)
	style.border_color = Color(0.28, 0.22, 0.15)
	add_theme_stylebox_override("panel", style)

func _refresh_morale_color(pct: float) -> void:
	if pct > 0.5:
		morale_bar.modulate = Color(0.2, 0.75, 0.3)
	elif pct > 0.25:
		morale_bar.modulate = Color(0.85, 0.65, 0.1)
	else:
		morale_bar.modulate = Color(0.85, 0.2, 0.15)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		emit_signal("card_clicked", _index)
