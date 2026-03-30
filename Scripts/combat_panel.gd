class_name CombatPanel
extends CanvasLayer

# ── Node refs ──────────────────────────────────────
@onready var hp_bar        = $PanelContainer/RowTop/PrincessBlock/HPBar
@onready var crest_segs    = $PanelContainer/RowTop/PrincessBlock/CrestSegments
@onready var stance_queue  = $PanelContainer/RowTop/StanceBlock/StanceQueue
@onready var cycle_dots    = $PanelContainer/RowTop/StanceBlock/CycleTimer/Dots
@onready var cycle_label   = $PanelContainer/RowTop/StanceBlock/CycleTimer/CycleLabel
@onready var authority_btn = $PanelContainer/RowTop/StanceBlock/AuthorityBtn
@onready var authority_sub = $PanelContainer/RowTop/StanceBlock/AuthoritySubmenu
@onready var btn_basic     = $PanelContainer/RowTop/ActionsBlock/ActionBasic
@onready var btn_ab1       = $PanelContainer/RowTop/ActionsBlock/ActionAbility1
@onready var btn_ab2       = $PanelContainer/RowTop/ActionsBlock/ActionAbility2
@onready var enemies_block = $PanelContainer/RowBottom/EnemiesBlock
@onready var ability_slots = $PanelContainer/RowBottom/AbilitiesBlock
@onready var tooltip_bar   = $PanelContainer/RowBottom/TooltipBar

# ── State ───────────────────────────────────────────
var selected_action: String = "basic"
var targeted_enemy: int     = -1
var authority_open: bool    = false
var cycle_timer: int        = 1     # counts to 2 then auto-cycles
var crest: int              = 0
var max_crest: int          = 5

var enemy_cards: Array = []
var can_act: bool = false

# ── Signals ─────────────────────────────────────────
signal action_confirmed(action_id: String, target_index: int)
signal authority_used(stance: String)

# ── Keyboard map ────────────────────────────────────
const ACTION_KEYS = { KEY_Z: "basic", KEY_X: "ab1", KEY_C: "ab2" }
const TARGET_KEYS = { KEY_Q: 0,       KEY_W: 1,     KEY_E: 2     }
const STANCE_KEYS = { KEY_1: "sovereign", KEY_2: "ambassador", KEY_3: "executioner" }

const BASIC_ACTIONS = {
	"sovereign":   "Brace",
	"ambassador":  "Unsettle",
	"executioner": "Strike",
}

func _ready() -> void:
	authority_sub.visible = false
	_refresh_crest()
	_refresh_cycle_timer()
	_refresh_stance_display()
	btn_basic.pressed.connect(func(): select_action("basic"))
	btn_ab1.pressed.connect(func():   select_action("ab1"))
	btn_ab2.pressed.connect(func():   select_action("ab2"))
	authority_btn.pressed.connect(toggle_authority)
	authority_sub.get_node("SovereignBtn").pressed.connect(func(): force_stance("sovereign"))
	authority_sub.get_node("AmbassadorBtn").pressed.connect(func(): force_stance("ambassador"))
	authority_sub.get_node("ExecutionerBtn").pressed.connect(func(): force_stance("executioner"))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var k = event.keycode

	if authority_open:
		if k in STANCE_KEYS:
			force_stance(STANCE_KEYS[k])
		elif k == KEY_ESCAPE or k == KEY_A:
			_close_authority()
		return

	if k in ACTION_KEYS:
		select_action(ACTION_KEYS[k])
	elif k in TARGET_KEYS:
		target_enemy(TARGET_KEYS[k])
	elif k == KEY_A:
		toggle_authority()
	elif k == KEY_ENTER:
		_confirm()

# ── Action selection ────────────────────────────────
func select_action(id: String) -> void:
	selected_action = id
	btn_basic.set_selected(id == "basic")
	btn_ab1.set_selected(id == "ab1")
	btn_ab2.set_selected(id == "ab2")
	var basic_name = BASIC_ACTIONS.get(stance_queue.get_primary(), "Action")
	var tips = {
		"basic": "%s — press Q / W / E to target." % basic_name,
		"ab1":   "Iron Crown — -20%% dmg for 2 turns.  →  Q / W / E to target.",
		"ab2":   "Royal Aegis — negate next hit.  →  Q / W / E to target.",
	}
	set_tooltip(tips.get(id, ""))

# ── Enemy targeting ─────────────────────────────────
func target_enemy(index: int) -> void:
	if index >= enemy_cards.size():
		return
	targeted_enemy = index
	for i in enemy_cards.size():
		enemy_cards[i].set_targeted(i == index)
	set_tooltip("▶  Confirm action on %s — press Enter." % enemy_cards[index].enemy_name)

# ── Confirm ─────────────────────────────────────────
func _confirm() -> void:
	if not can_act or selected_action == "" or targeted_enemy == -1:
		set_tooltip("Select an action, then target an enemy.")
		return
	emit_signal("action_confirmed", selected_action, targeted_enemy)
	can_act = false
	cycle_timer += 1
	if cycle_timer > 2:
		cycle_timer = 1
		_auto_cycle()
	else:
		_refresh_cycle_timer()
	set_tooltip("Action confirmed. Enemy turn…")

func _auto_cycle() -> void:
	stance_queue.cycle()
	crest = min(max_crest, crest + 1)
	_refresh_crest()
	_refresh_cycle_timer()
	_refresh_stance_display()

# ── Authority ───────────────────────────────────────
func toggle_authority() -> void:
	if crest < 3:
		set_tooltip("Not enough Crest to use Authority. Need 3.")
		return
	authority_open = !authority_open
	authority_sub.visible = authority_open
	if authority_open:
		set_tooltip("Authority — choose stance to force. Press 1 / 2 / 3 or click.")

func force_stance(stance: String) -> void:
	crest -= 3
	_close_authority()
	_refresh_crest()
	stance_queue.force_primary(stance)
	_refresh_stance_display()
	emit_signal("authority_used", stance)
	set_tooltip("Authority — %s forced to Primary." % stance.capitalize())

func _close_authority() -> void:
	authority_open = false
	authority_sub.visible = false

# ── UI refresh ───────────────────────────────────────
func _refresh_crest() -> void:
	var segs = crest_segs.get_children()
	for i in segs.size():
		segs[i].modulate.a = 1.0 if i < crest else 0.25
	authority_btn.disabled = crest < 3

func _refresh_cycle_timer() -> void:
	var dots = cycle_dots.get_children()
	for i in dots.size():
		dots[i].modulate.a = 1.0 if i < cycle_timer else 0.25
	cycle_label.text = "next turn" if cycle_timer == 2 else "1 turn"

func _refresh_stance_display() -> void:
	var primary = stance_queue.get_primary()
	var basic_name = BASIC_ACTIONS.get(primary, "Action")
	btn_basic.name_label.text = basic_name
	if selected_action == "basic":
		set_tooltip("%s — press Q / W / E to target." % basic_name)

func set_player_active(active: bool) -> void:
	can_act = active

func set_tooltip(msg: String) -> void:
	tooltip_bar.text = msg

# ── Called by CombatManager ──────────────────────────
func register_enemy_cards(cards: Array) -> void:
	enemy_cards = cards

func update_hp(current: float, maximum: float) -> void:
	hp_bar.value = (current / maximum) * 100.0
