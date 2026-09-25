class_name BattleMenu
extends CanvasLayer

# ── Signals ──────────────────────────────────────────
signal action_confirmed(action_id: String, target_index: int)
signal authority_used(stance: String)
signal break_confirmed(action: EnemyAction, target_index: int)

# ── Node refs ────────────────────────────────────────
@onready var _player_panel: PlayerPanel = $Control/MarginContainer/VBoxContainer/TopRow/PlayerPanel
@onready var _stance_panel: StancePanel = $Control/MarginContainer/VBoxContainer/TopRow/StancePanel
@onready var _action_panel: ActionPanel = $Control/MarginContainer/VBoxContainer/TopRow/ActionPanel
@onready var _dialogue_bar: Label       = $Control/MarginContainer/VBoxContainer/DialogueBar
@onready var _tooltip_bar:  Label       = $Control/MarginContainer/VBoxContainer/"Tooltip bar"

# ── Player model ──────────────────────────────────────
# Owns stances + Crest. A default instance is created so scripted nodes
# (e.g. the 1-1 tutorial) work standalone; system-driven nodes inject their
# own PlayerState and the setter rebinds the display.
var player_state: PlayerState = PlayerState.new():
	set(value):
		if value == null or value == player_state:
			return
		_unbind_player_state()
		player_state = value
		if is_node_ready():
			_bind_player_state()

# ── Shortcuts (let external scripts access these) ────
var stance_queue: StanceState:
	get: return player_state.stances

var stance_panel: StancePanel:
	get: return _stance_panel

# Temporary diagnostic logging for the reported post-break soft-lock.
# Flip to false (or strip the _dbg calls) once the bug is caught.
const COMBAT_DEBUG := true

# ── Menu phases ──────────────────────────────────────
# Classic JRPG flow: pick an action, pick a target, confirm.
# Authority is reachable only while still choosing an action (PHASE_ACTION);
# once an action is selected it is locked until the player backs out (Esc).
enum Phase { ACTION, AUTHORITY, TARGET }

const ITEM_AUTHORITY: int = 3          # 4th entry in the action cursor ring
const SLOT_IDS: Array    = ["basic", "ab1", "ab2"]
const STANCE_ORDER: Array = ["sovereign", "ambassador", "executioner"]

var _phase: int         = Phase.ACTION
var _action_cursor: int = 0            # 0–2 = action slots, 3 = Authority
var _stance_cursor: int = 0            # 0–2 within the Authority submenu

# ── State ────────────────────────────────────────────
var selected_action: String = "basic"
var targeted_enemy:  int    = -1
const CREST_PER_CYCLE: int  = 1
var can_act:     bool  = false
var enemy_cards: Array[EnemyCard] = []

func _dbg(msg: String) -> void:
	if COMBAT_DEBUG:
		print("[combat/menu] ", msg)

# ── Break mode ────────────────────────────────────────
var _break_mode:     bool        = false
var _break_actions:  Array       = []
var _break_selected: EnemyAction = null

# ── Tweens ────────────────────────────────────────────
var _auth_tween: Tween
var _dlg_tween:  Tween

# ── SFX ──────────────────────────────────────────────
var _sfx_click: AudioStreamPlayer
var _sfx_hover: AudioStreamPlayer
var _sfx_cycle: AudioStreamPlayer

# ── Tutorial ─────────────────────────────────────────
var _tutorial_locked_actions: Array = []
var _tutorial_lock_authority: bool  = false

# ── Ability loadout ───────────────────────────────────
# Cooldowns are owned by AbilitySystem; injected by node scripts that use
# abilities. Stays null in scripted nodes (e.g. tutorial) that hide them.
var ability_system: AbilitySystem = null
var _equipped: Array = []

const BASIC_ACTIONS = {
	"sovereign":   "Brace",
	"ambassador":  "Unsettle",
	"executioner": "Strike",
}

const COMBO_IDENTITIES = {
	"sovereign_ambassador":   "Counter-Control",
	"sovereign_executioner":  "Iron Bulwark",
	"ambassador_sovereign":   "Fortress",
	"ambassador_executioner": "Burst Assassin",
	"executioner_sovereign":  "Escape Hatch",
	"executioner_ambassador": "Manipulator",
}

const COMBO_DESCRIPTIONS = {
	"sovereign_ambassador":   "Brace — damage halved; each attacker loses Morale on hit.",
	"sovereign_executioner":  "Brace — damage halved; auto-retaliates 8 damage on hit.",
	"ambassador_sovereign":   "Unsettle — Morale damage + 30%% defense raised this turn.",
	"ambassador_executioner": "Unsettle — Morale damage; bonus HP damage if threshold crossed.",
	"executioner_sovereign":  "Strike — deals damage + heals 40%% of damage dealt.",
	"executioner_ambassador": "Strike — deals HP damage and Morale damage simultaneously.",
}

# needs_target: false = self/queue action — executes on select, no target phase.
const ABILITY_POOL: Dictionary = {
	"edict_of_delay": {"id": "edict_of_delay", "name": "Edict of Delay", "stance_tag": "sovereign",   "rhythm_tag": "command", "stance_locked": false, "cooldown_max": 2, "needs_target": false, "desc": "Next auto-cycle postponed. Primary stance holds 1 extra turn."},
	"royal_aegis":    {"id": "royal_aegis",    "name": "Royal Aegis",    "stance_tag": "sovereign",   "rhythm_tag": "command", "stance_locked": false, "cooldown_max": 2, "needs_target": false, "desc": "Negate next hit; store as Strike bonus."},
	"gaslight":       {"id": "gaslight",       "name": "Gaslight",       "stance_tag": "ambassador",  "rhythm_tag": "taunt",   "stance_locked": false, "cooldown_max": 2, "needs_target": false, "desc": "Swap Secondary and queued stances immediately."},
	"silver_tongue":  {"id": "silver_tongue",  "name": "Silver Tongue",  "stance_tag": "ambassador",  "rhythm_tag": "taunt",   "stance_locked": false, "cooldown_max": 2, "needs_target": true,  "desc": "Deal 15%% of enemy max Morale as damage."},
	"the_shortcut":   {"id": "the_shortcut",   "name": "The Shortcut",   "stance_tag": "executioner", "rhythm_tag": "slash",   "stance_locked": false, "cooldown_max": 2, "needs_target": false, "desc": "Instantly cycle queue. Free basic action follows."},
	"clean_cut":      {"id": "clean_cut",      "name": "Clean Cut",      "stance_tag": "executioner", "rhythm_tag": "slash",   "stance_locked": false, "cooldown_max": 3, "needs_target": false, "desc": "Next kill restores 1 Crest."},
}

# ── Ready ─────────────────────────────────────────────
func _ready() -> void:
	_setup_sfx()
	_load_equipped_abilities()
	_action_panel.setup(_equipped)
	_stance_panel.authority_sub.visible = false
	_bind_player_state()

	# Mouse clicks move the cursor and then run the same selection path the
	# keyboard uses, so both input methods share one state machine.
	_action_panel.basic_pressed.connect(func(): _click_item(0))
	_action_panel.ability_pressed.connect(func(slot: int): _click_item(slot + 1))

	_stance_panel.authority_btn.focus_mode = Control.FOCUS_NONE
	_stance_panel.authority_btn.pressed.connect(func(): _click_item(ITEM_AUTHORITY))
	for i in STANCE_ORDER.size():
		var btn: Button = _stance_panel.authority_sub.get_node(
			"%sBtn" % STANCE_ORDER[i].capitalize())
		btn.focus_mode = Control.FOCUS_NONE
		var stance: String = STANCE_ORDER[i]
		btn.pressed.connect(func():
			if _phase == Phase.AUTHORITY:
				_sfx_click.play()
				force_stance(stance))

	_refresh_cursor()

func _click_item(item: int) -> void:
	if not can_act or _phase != Phase.ACTION:
		return
	_sfx_click.play()
	_action_cursor = item
	_refresh_cursor()
	_select_current_item()

func _setup_sfx() -> void:
	_sfx_click = AudioStreamPlayer.new()
	_sfx_hover = AudioStreamPlayer.new()
	_sfx_cycle = AudioStreamPlayer.new()
	_sfx_click.stream       = load("res://Assets/sounds/button_click.mp3")
	_sfx_hover.stream       = load("res://Assets/sounds/button_hover.mp3")
	_sfx_cycle.stream       = load("res://Assets/sounds/button_click.mp3")
	_sfx_click.volume_db    = -10
	_sfx_hover.volume_db    = -10
	_sfx_cycle.volume_db    = -8
	_sfx_cycle.pitch_scale  = 0.6
	add_child(_sfx_click)
	add_child(_sfx_hover)
	add_child(_sfx_cycle)

# ── Input ─────────────────────────────────────────────
func _unhandled_key_input(event: InputEvent) -> void:
	if not can_act or not event is InputEventKey or not event.pressed:
		return
	var k: int = event.keycode
	var accept: bool = k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE
	var cancel: bool = k == KEY_ESCAPE or k == KEY_BACKSPACE

	match _phase:
		Phase.ACTION:
			if k == KEY_UP:
				_move_action_cursor(-1)
			elif k == KEY_DOWN:
				_move_action_cursor(1)
			elif accept:
				_select_current_item()
			else:
				return
		Phase.AUTHORITY:
			if k == KEY_UP:
				_move_stance_cursor(-1)
			elif k == KEY_DOWN:
				_move_stance_cursor(1)
			elif accept:
				_sfx_click.play()
				force_stance(STANCE_ORDER[_stance_cursor])
			elif cancel:
				_sfx_click.play()
				_close_authority()
			else:
				return
		Phase.TARGET:
			if k == KEY_LEFT:
				_move_target_cursor(-1)
			elif k == KEY_RIGHT:
				_move_target_cursor(1)
			elif accept:
				_sfx_click.play()
				_confirm()
			elif cancel:
				_sfx_click.play()
				_back_to_action_phase()
			else:
				return
	get_viewport().set_input_as_handled()

# ── Action phase ──────────────────────────────────────
# The cursor ring: every visible action slot, plus Authority when it is
# available (not in break mode, not tutorial-locked).
func _action_items() -> Array:
	var items: Array = []
	if _break_mode:
		for i in mini(_break_actions.size(), SLOT_IDS.size()):
			items.append(i)
		return items
	for i in SLOT_IDS.size():
		if _action_panel.is_slot_visible(i):
			items.append(i)
	if not _tutorial_lock_authority:
		items.append(ITEM_AUTHORITY)
	return items

func _move_action_cursor(step: int) -> void:
	var items: Array = _action_items()
	if items.is_empty():
		return
	var at: int = items.find(_action_cursor)
	if at == -1:
		at = 0
	else:
		at = wrapi(at + step, 0, items.size())
	_action_cursor = items[at]
	_sfx_hover.play()
	_refresh_cursor()
	_preview_current_item()

func _select_current_item() -> void:
	if _action_cursor == ITEM_AUTHORITY:
		_open_authority()
		return

	if _break_mode:
		if _action_cursor >= _break_actions.size():
			return
		_break_selected = _break_actions[_action_cursor]
		_sfx_click.play()
		_flash_action_btn(_action_cursor)
		_enter_target_phase()
		return

	var btn: Button = _action_panel.get_btn(_action_cursor)
	if btn != null and btn.disabled:
		set_tooltip("%s can't be used right now." % btn.text)
		return

	selected_action = SLOT_IDS[_action_cursor]
	_sfx_click.play()
	_flash_action_btn(_action_cursor)

	if _action_needs_target(selected_action):
		_enter_target_phase()
	else:
		# Self / queue action — no target step, it resolves on the spot.
		targeted_enemy = -1
		_dbg("action_confirmed (no target): %s" % selected_action)
		emit_signal("action_confirmed", selected_action, -1)
		can_act = false
		set_tooltip("Action confirmed. Enemy turn…")

func _action_needs_target(id: String) -> bool:
	if _break_mode:
		return true
	if id == "basic":
		# Brace defends the princess; Unsettle and Strike reach for an enemy.
		return stance_queue.get_primary() != "sovereign"
	var slot: int = SLOT_IDS.find(id)
	if slot <= 0:
		return false
	var ab: Dictionary = get_equipped_ability(slot - 1)
	return ab.get("needs_target", false)

# ── Target phase ──────────────────────────────────────
func _live_targets() -> Array:
	var live: Array = []
	for i in enemy_cards.size():
		if is_instance_valid(enemy_cards[i]) and not enemy_cards[i].is_dead:
			live.append(i)
	return live

func _enter_target_phase() -> void:
	var live: Array = _live_targets()
	if live.is_empty():
		# No target UI at all (scripted tutorial) — the node script knows who
		# the sole enemy is; confirm straight through.
		targeted_enemy = 0
		_confirm()
		return
	_phase = Phase.TARGET
	if not targeted_enemy in live:
		targeted_enemy = live[0]
	_highlight_target()
	_refresh_cursor()

func _move_target_cursor(step: int) -> void:
	var live: Array = _live_targets()
	if live.is_empty():
		return
	var at: int = live.find(targeted_enemy)
	at = 0 if at == -1 else wrapi(at + step, 0, live.size())
	targeted_enemy = live[at]
	_sfx_hover.play()
	_highlight_target()

func _highlight_target() -> void:
	for i in enemy_cards.size():
		if is_instance_valid(enemy_cards[i]):
			enemy_cards[i].set_targeted(i == targeted_enemy)
	# Cards free themselves when their enemy dies, so a stale index is possible.
	var name: String = "?"
	if targeted_enemy >= 0 and targeted_enemy < enemy_cards.size() \
			and is_instance_valid(enemy_cards[targeted_enemy]):
		name = enemy_cards[targeted_enemy].enemy_name
	set_tooltip("▶  %s — ← / → to choose, Enter to confirm, Esc to go back." % name)

func _back_to_action_phase() -> void:
	_phase = Phase.ACTION
	targeted_enemy = -1
	for card in enemy_cards:
		if is_instance_valid(card):
			card.set_targeted(false)
	_refresh_cursor()
	_preview_current_item()

# ── Cursor display ────────────────────────────────────
func _refresh_cursor() -> void:
	var on_action: bool = _phase == Phase.ACTION
	_action_panel.show_cursor(_action_cursor if on_action and _action_cursor < SLOT_IDS.size() else -1)
	var auth_selected: bool = on_action and _action_cursor == ITEM_AUTHORITY
	_stance_panel.authority_btn.self_modulate = \
		Color(1.8, 1.5, 0.7) if auth_selected else Color.WHITE
	_refresh_stance_cursor()

func _refresh_stance_cursor() -> void:
	for i in STANCE_ORDER.size():
		var btn: Button = _stance_panel.authority_sub.get_node(
			"%sBtn" % STANCE_ORDER[i].capitalize())
		btn.self_modulate = Color(1.8, 1.5, 0.7) \
			if _phase == Phase.AUTHORITY and i == _stance_cursor else Color.WHITE

func _move_stance_cursor(step: int) -> void:
	_stance_cursor = wrapi(_stance_cursor + step, 0, STANCE_ORDER.size())
	_sfx_hover.play()
	_refresh_stance_cursor()
	set_tooltip("Authority — force %s as Primary. Enter to commit, Esc to cancel."
		% STANCE_ORDER[_stance_cursor].capitalize())

# Shows the tooltip for whatever the action cursor currently sits on.
func _preview_current_item() -> void:
	if _break_mode:
		if _action_cursor < _break_actions.size():
			set_tooltip("%s — Enter to choose this command."
				% _break_actions[_action_cursor].action_name)
		return
	if _action_cursor == ITEM_AUTHORITY:
		set_tooltip("Authority — spend 3 Crest to force your Primary stance.")
		return
	select_action(SLOT_IDS[_action_cursor])

# ── Break mode ────────────────────────────────────────
# The enemy's own moveset replaces the action list; Authority is unavailable.
func enter_morale_break(actions: Array) -> void:
	_dbg("enter_morale_break: %d actions" % actions.size())
	if _phase == Phase.AUTHORITY:
		_close_authority()
	_break_mode     = true
	_break_actions  = actions
	_break_selected = null
	selected_action = ""
	targeted_enemy  = -1
	_phase          = Phase.ACTION
	_action_cursor  = 0

	for i in SLOT_IDS.size():
		var btn: Button = _action_panel.get_btn(i)
		if btn == null:
			continue
		if i > 0:
			_action_panel.set_slot_visible(i - 1, true)
		if i < actions.size():
			btn.text       = actions[i].action_name
			btn.disabled   = false
			btn.modulate.a = 1.0
		else:
			btn.text       = "—"
			btn.disabled   = true
			btn.modulate.a = 0.4

	can_act = true
	_refresh_cursor()
	_preview_current_item()

func exit_morale_break() -> void:
	_dbg("exit_morale_break")
	_break_mode     = false
	_break_actions  = []
	_break_selected = null
	_action_panel.get_btn(0).disabled = false
	can_act = false
	_phase          = Phase.ACTION
	_action_cursor  = 0
	_refresh_stance_display()
	_refresh_cursor()

# ── Action tooltip ────────────────────────────────────
# Describes an action without committing to it — the cursor calls this as it
# moves. Committing happens in _select_current_item().
func select_action(id: String) -> void:
	var primary:   String = stance_queue.get_primary()
	var secondary: String = stance_queue.get_secondary()
	var combo_key: String = primary + "_" + secondary
	var identity:  String = COMBO_IDENTITIES.get(combo_key, "")
	var desc:      String = COMBO_DESCRIPTIONS.get(combo_key, "")
	var basic_tip: String = "[%s] %s" % [identity, desc] if identity != "" \
							else "%s" % BASIC_ACTIONS.get(primary, "Action")
	if id == "basic":
		set_tooltip(basic_tip)
	else:
		var slot: int = {"ab1": 0, "ab2": 1, "ab3": 2}.get(id, 0)
		var ab: Dictionary = get_equipped_ability(slot)
		if not ab.is_empty():
			var mismatch: String = AbilitySystem.get_mismatch(ab.get("stance_tag", ""), primary)
			var tip: String = "%s — %s" % [ab.get("name", ""), ab.get("desc", "")]
			if mismatch == "adjacent":
				tip += "  [50%% — mismatch]"
			elif mismatch == "opposite":
				tip += "  [STANCE MISMATCH — unusable]"
			set_tooltip(tip)

# ── Enemy targeting ───────────────────────────────────
# Mouse path: a click during the target phase moves the cursor; clicking the
# already-targeted card confirms it.
func target_enemy(index: int) -> void:
	if _phase != Phase.TARGET or index < 0 or index >= enemy_cards.size():
		return
	if not is_instance_valid(enemy_cards[index]) or enemy_cards[index].is_dead:
		return
	_sfx_click.play()
	if targeted_enemy == index:
		_confirm()
		return
	targeted_enemy = index
	_highlight_target()

# ── Confirm ───────────────────────────────────────────
func _confirm() -> void:
	if not can_act:
		_dbg("confirm BLOCKED: can_act=false (break_mode=%s sel=%s tgt=%s)"
			% [_break_mode, selected_action, targeted_enemy])
		return

	if _break_mode:
		if _break_selected == null or targeted_enemy == -1:
			_dbg("confirm incomplete in break mode: selected=%s tgt=%s"
				% [_break_selected, targeted_enemy])
			set_tooltip("Select an action, then choose a target.")
			return
		_dbg("break_confirmed: %s -> enemy %d" % [_break_selected.action_name, targeted_enemy])
		emit_signal("break_confirmed", _break_selected, targeted_enemy)
		can_act = false
		return

	if selected_action == "" or targeted_enemy == -1:
		_dbg("confirm incomplete: sel=%s tgt=%s" % [selected_action, targeted_enemy])
		set_tooltip("Select an action, then target an enemy.")
		return
	_dbg("action_confirmed: %s -> enemy %d" % [selected_action, targeted_enemy])
	emit_signal("action_confirmed", selected_action, targeted_enemy)
	can_act = false
	set_tooltip("Action confirmed. Enemy turn…")

# ── Player model binding ──────────────────────────────
func _bind_player_state() -> void:
	player_state.crest_changed.connect(_on_crest_changed)
	player_state.stances.changed.connect(_on_stances_changed)
	_player_panel.set_crest(player_state.crest)
	_stance_panel.stance_queue.display(
		player_state.stances.get_primary(), player_state.stances.get_secondary())
	_refresh_stance_display()

func _unbind_player_state() -> void:
	if player_state.crest_changed.is_connected(_on_crest_changed):
		player_state.crest_changed.disconnect(_on_crest_changed)
	if player_state.stances.changed.is_connected(_on_stances_changed):
		player_state.stances.changed.disconnect(_on_stances_changed)

func _on_crest_changed(current: int) -> void:
	_player_panel.set_crest(current)
	_refresh_stance_display()

func _on_stances_changed(primary: String, secondary: String) -> void:
	_stance_panel.stance_queue.display(primary, secondary)
	_refresh_stance_display()

# ── Auto-cycle ────────────────────────────────────────
func auto_cycle() -> void:
	player_state.stances.cycle()
	player_state.add_crest(CREST_PER_CYCLE)
	_sfx_cycle.play()
	var queue_widget: StanceQueue = _stance_panel.stance_queue
	var tw := create_tween()
	tw.tween_property(queue_widget, "modulate", Color(1.6, 1.4, 0.8), 0.07)
	tw.tween_property(queue_widget, "modulate", Color.WHITE, 0.3).set_ease(Tween.EASE_OUT)

# ── Authority ─────────────────────────────────────────
# Only reachable from the action phase — once an action is chosen, the player
# must back out (Esc) before Authority is available again.
func _open_authority() -> void:
	if _tutorial_lock_authority or _break_mode or _phase != Phase.ACTION:
		return
	if player_state.crest < 3:
		_sfx_click.play()
		set_tooltip("Not enough Crest to use Authority. Need 3.")
		var auth_btn: Button = _stance_panel.authority_btn
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		for _i in 3:
			tw.tween_property(auth_btn, "position:x", auth_btn.position.x + 4.0, 0.04)
			tw.tween_property(auth_btn, "position:x", auth_btn.position.x - 4.0, 0.04)
		tw.tween_property(auth_btn, "position:x", auth_btn.position.x, 0.04)
		return

	_sfx_click.play()
	_phase         = Phase.AUTHORITY
	_stance_cursor = STANCE_ORDER.find(stance_queue.get_primary())
	if _stance_cursor == -1:
		_stance_cursor = 0
	if _auth_tween:
		_auth_tween.kill()
	_stance_panel.authority_sub.modulate.a = 0.0
	_stance_panel.authority_sub.visible    = true
	_auth_tween = create_tween().set_ease(Tween.EASE_OUT)
	_auth_tween.tween_property(_stance_panel.authority_sub, "modulate:a", 1.0, 0.15)
	_refresh_cursor()
	set_tooltip("Authority — ↑ / ↓ to choose a stance, Enter to force, Esc to cancel.")

# Authority does not consume the turn — the player returns to the action menu
# and still acts this turn, now on the forced stance.
func force_stance(stance: String) -> void:
	if not player_state.spend_crest(3):
		return
	_close_authority()
	player_state.stances.force_primary(stance)
	emit_signal("authority_used", stance)
	set_tooltip("Authority — %s forced to Primary. Now choose your action."
		% stance.capitalize())

func _close_authority() -> void:
	_phase = Phase.ACTION
	if _auth_tween:
		_auth_tween.kill()
	_auth_tween = create_tween().set_ease(Tween.EASE_IN)
	_auth_tween.tween_property(_stance_panel.authority_sub, "modulate:a", 0.0, 0.12)
	_auth_tween.tween_callback(func(): _stance_panel.authority_sub.visible = false)
	_action_cursor = 0
	_refresh_cursor()

# ── UI refresh ────────────────────────────────────────
func _refresh_stance_display() -> void:
	var primary:   String = stance_queue.get_primary()
	var secondary: String = stance_queue.get_secondary()
	var combo_key: String = primary + "_" + secondary
	var identity:  String = COMBO_IDENTITIES.get(combo_key, "")
	var desc:      String = COMBO_DESCRIPTIONS.get(combo_key, "")

	var basic_btn: Button = _action_panel.get_btn(0)
	basic_btn.text        = BASIC_ACTIONS.get(primary, "Action")
	basic_btn.disabled    = "basic" in _tutorial_locked_actions

	var executioner_primary: bool = primary == "executioner"
	for card in enemy_cards:
		if is_instance_valid(card):
			card.set_executioner_mode(executioner_primary)

	var states: Array = []
	for i in 2:
		var ab: Dictionary = get_equipped_ability(i)
		var cd: int        = ability_system.get_cooldown_remaining(i) if ability_system != null else 0
		var slot_id: String = ["ab1", "ab2", "ab3"][i]
		var tutorial_locked: bool = slot_id in _tutorial_locked_actions
		var btn: Button = _action_panel.get_btn(i + 1)

		if ab.is_empty():
			states.append({"label": "—", "disabled": true})
			btn.modulate.a = 0.4
			continue
		if cd > 0:
			states.append({"label": "%s [%d]" % [ab.get("name", ""), cd], "disabled": true})
			btn.modulate.a = 0.4
			continue

		var mismatch: String = AbilitySystem.get_mismatch(ab.get("stance_tag", ""), primary)
		var is_locked: bool  = ab.get("stance_locked", false) and mismatch != "none"
		var disabled: bool   = tutorial_locked or is_locked or mismatch == "opposite"
		states.append({"label": ab.get("name", "—"), "disabled": disabled})
		if disabled:
			btn.modulate.a = 0.35
		elif mismatch == "adjacent":
			btn.modulate.a = 0.70
		else:
			btn.modulate.a = 1.0

	_action_panel.refresh(states)

	_stance_panel.authority_btn.disabled = player_state.crest < 3 \
		or _tutorial_lock_authority or _break_mode or _phase != Phase.ACTION

	if _phase == Phase.ACTION and not _break_mode and _action_cursor == 0:
		var tip: String = "[%s] %s" % [identity, desc] if identity != "" \
						  else "%s" % BASIC_ACTIONS.get(primary, "Action")
		set_tooltip(tip)

func _load_equipped_abilities() -> void:
	_equipped.clear()
	for id in GameState.equipped_abilities:
		_equipped.append(ABILITY_POOL.get(id, {}))
	while _equipped.size() < 3:
		_equipped.append({})

func get_equipped_ability(slot: int) -> Dictionary:
	return _equipped[slot] if slot < _equipped.size() else {}

func show_chain_feedback(count: int, tag: String) -> void:
	const TAG_COLORS = {
		"slash":   Color(0.90, 0.15, 0.15),
		"taunt":   Color(0.70, 0.70, 0.85),
		"command": Color(0.85, 0.65, 0.10),
	}
	var col: Color = TAG_COLORS.get(tag, Color.WHITE)
	for i in 2:
		var btn: Button = _action_panel.get_btn(i + 1)
		if btn == null:
			continue
		var tw := create_tween().set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate", Color(col.r * 1.5, col.g * 1.5, col.b * 1.5, 1.0), 0.08)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.45)
	if count >= 4:
		set_tooltip("CHAIN %d — Free basic action next turn!" % count)
	elif count == 3:
		set_tooltip("Chain %d — last cooldown reduced." % count)
	elif count == 2:
		set_tooltip("Chain 2 — +1 Crest!")

func apply_tutorial_config(config: Dictionary) -> void:
	_tutorial_locked_actions = config.get("disabled_actions", [])
	_tutorial_lock_authority = config.get("lock_authority", false)

	var hidden: Array = config.get("hidden_actions", [])
	const ABILITY_SLOT_IDS := ["ab1", "ab2"]
	for i in 2:
		_action_panel.set_slot_visible(i, ABILITY_SLOT_IDS[i] not in hidden)

	_action_cursor = 0
	_refresh_stance_display()
	_refresh_cursor()
	var hint: String = config.get("hint", "")
	if hint != "":
		set_tooltip(hint)

func gain_crest(amount: int) -> void:
	player_state.add_crest(amount)

func set_player_active(active: bool) -> void:
	_dbg("set_player_active(%s)" % active)
	can_act = active

func refresh_display() -> void:
	_refresh_stance_display()

# Moves the menu cursor onto a slot (used by scripted tutorial beats).
func focus_action_btn(slot: int) -> void:
	_phase         = Phase.ACTION
	_action_cursor = slot
	_refresh_cursor()

func unfocus_action_btn(_slot: int) -> void:
	_action_panel.show_cursor(-1)

func set_tooltip(msg: String) -> void:
	_tooltip_bar.text = msg

# ── HP ────────────────────────────────────────────────
func update_hp(current: float, maximum: float) -> void:
	_player_panel.set_hp(current, maximum)

# ── Called by node scripts ────────────────────────────
func register_enemy_cards(cards: Array[EnemyCard]) -> void:
	enemy_cards = cards

# Called at the start of each player turn — rewinds to the action phase.
func reset_targeting() -> void:
	targeted_enemy  = -1
	selected_action = "basic"
	_phase          = Phase.ACTION
	_action_cursor  = 0
	for card in enemy_cards:
		if is_instance_valid(card):
			card.set_targeted(false)
	_refresh_cursor()

# ── Enemy dialogue (non-blocking quip bar) ────────────
func show_dialogue(text: String, speaker: String = "") -> void:
	if text.is_empty():
		return
	_dialogue_bar.text = ('"%s" — %s' % [text, speaker]) if speaker != "" else ('"%s"' % text)
	if _dlg_tween:
		_dlg_tween.kill()
	_dialogue_bar.modulate.a = 0.0
	_dlg_tween = create_tween().set_ease(Tween.EASE_OUT)
	_dlg_tween.tween_property(_dialogue_bar, "modulate:a", 1.0, 0.4)
	_dlg_tween.tween_interval(4.0)
	_dlg_tween.tween_property(_dialogue_bar, "modulate:a", 0.0, 1.0)

# ── Input feedback ───────────────────────────────────
func _flash_action_btn(slot: int) -> void:
	var btn := _action_panel.get_btn(slot)
	if not is_instance_valid(btn):
		return
	btn.self_modulate = Color(2.0, 2.0, 1.4, 1.0)
	var tw := create_tween().set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "self_modulate", Color.WHITE, 0.25)

# ── Morale break flash ────────────────────────────────
func flash_enemy_break(index: int) -> void:
	if index < 0 or index >= enemy_cards.size():
		return
	var card = enemy_cards[index]
	# A dead card is mid-dismissal; a break flash would fight that tween.
	if not is_instance_valid(card) or card.is_dead:
		return
	var tw := create_tween().set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2(1.18, 1.18), 0.12)
	tw.tween_property(card, "modulate", Color(0.65, 0.25, 1.0, 1.0), 0.08)
	tw.tween_interval(0.45)
	tw.tween_property(card, "modulate", Color.WHITE, 0.4)
	tw.tween_property(card, "scale", Vector2(1.0, 1.0), 0.3)
	await tw.finished
