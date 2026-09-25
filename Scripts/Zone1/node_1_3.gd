extends Zone1Node

# Node 1-3 — the first unscripted battle.
# Runs the full combat loop through the pluggable systems:
# PlayerState / AbilitySystem / EnemyTurnSystem / MoraleBreakSystem.

const ENEMY_CARD_SCENE := preload("res://Scenes/enemy_card.tscn")
const ABILITY_SLOTS := {"ab1": 0, "ab2": 1, "ab3": 2}

@onready var _menu:        BattleMenu    = $BattleMenu
@onready var _enemy_group: EnemyGroup    = $EnemyGroup
@onready var _princess:    Princess      = $Princess
@onready var _card_layer:  Control       = $CardLayer

var _player:       PlayerState
var _abilities:    AbilitySystem
var _enemy_turns:  EnemyTurnSystem
var _break_system: MoraleBreakSystem

# Fixed slots so Q/W/E targeting stays stable — dead slots become null.
var _enemies: Array[EnemyController] = []
var _cards:   Array[EnemyCard]       = []
var _pending_breaks: Array[EnemyController] = []

var _last_hp:    Dictionary = {}  # enemy instance id → hp, for damage_dealt tracking
var _free_basic: bool       = false
var _fight_over: bool       = false

var _fight: Dictionary = {
	"damage_dealt":   0.0,
	"damage_taken":   0.0,
	"morale_breaks":  0,
	"authority_uses": 0,
	"turns":          0,
}

func _dbg(msg: String) -> void:
	if BattleMenu.COMBAT_DEBUG:
		print("[combat/node] ", msg)

func _ready() -> void:
	_princess.playAnimation("entrance")
	_setup_systems()
	_setup_enemies()

	_menu.action_confirmed.connect(_on_action_confirmed)
	_menu.authority_used.connect(func(_stance: String): _fight["authority_uses"] += 1)

	_start_battle.call_deferred()

# ── Setup ─────────────────────────────────────────────

func _setup_systems() -> void:
	_player = PlayerState.new()
	_menu.player_state = _player
	_player.hp_changed.connect(_menu.update_hp)
	_player.damage_taken.connect(_on_player_hit)
	_player.player_died.connect(_on_player_died)

	_abilities = AbilitySystem.new()
	add_child(_abilities)
	_abilities.player_state = _player
	_abilities.combat_panel = _menu
	_menu.ability_system = _abilities
	_abilities.crest_gained.connect(_menu.gain_crest)
	for i in mini(GameState.equipped_abilities.size(), _abilities.equipped.size()):
		_abilities.equipped[i] = BattleMenu.ABILITY_POOL.get(GameState.equipped_abilities[i], {})

	_enemy_turns = EnemyTurnSystem.new()
	add_child(_enemy_turns)
	_enemy_turns.init(_player, _menu)

	_break_system = MoraleBreakSystem.new()
	add_child(_break_system)
	_break_system.combat_panel = _menu

	_player.reset()

func _setup_enemies() -> void:
	var roster := _enemy_group.get_enemies()
	for i in roster.size():
		var enemy: EnemyController = roster[i]
		_enemies.append(enemy)
		_last_hp[enemy.get_instance_id()] = enemy.current_hp

		var card: EnemyCard = ENEMY_CARD_SCENE.instantiate()
		_card_layer.add_child(card)
		card.setup(enemy.definition, i)
		card.card_clicked.connect(_menu.target_enemy)
		_cards.append(card)

		# Cards float above their own enemy rather than sitting in a fixed row.
		# Re-anchored on resize because a card's width isn't known until it has
		# laid out its name and tier badge.
		_anchor_card(card, enemy)
		card.resized.connect(_anchor_card.bind(card, enemy))

		enemy.hp_changed.connect(_on_enemy_hp_changed.bind(enemy, card))
		enemy.morale_changed.connect(card.update_morale)
		enemy.intent_selected.connect(
			func(action: EnemyAction): card.update_intent(action, GameState.wit))
		enemy.threshold_crossed.connect(_on_threshold_crossed.bind(enemy))
		enemy.morale_broken.connect(_on_morale_broken.bind(enemy))
		enemy.died.connect(_on_enemy_died.bind(i), CONNECT_ONE_SHOT)

		# Enemies rolled their first intent in _ready(), before these connections
		card.update_intent(enemy.current_intent, GameState.wit)

	_menu.register_enemy_cards(_cards)
	_menu.refresh_display()

	# Cards are free-floating (positioned on CardLayer, not inside a container),
	# so they never auto-collapse to their content. Force each to its content
	# size once labels have laid out, then re-anchor above its enemy.
	call_deferred("_relayout_cards")

func _relayout_cards() -> void:
	for i in _cards.size():
		var card: EnemyCard = _cards[i]
		if is_instance_valid(card) and i < _enemies.size():
			card.reset_size()
			_anchor_card(card, _enemies[i])

# ── Battle flow ───────────────────────────────────────

func _start_battle() -> void:
	await get_tree().create_timer(0.8).timeout
	var first: EnemyController = _enemies[0] if not _enemies.is_empty() else null
	if first != null:
		var line: String = first.definition.dialogue_lines.get("battle_start", "")
		if line != "":
			_menu.show_dialogue(line, first.definition.enemy_name)
	_begin_player_turn(true)

func _begin_player_turn(first_turn: bool = false) -> void:
	if _fight_over:
		return
	_fight["turns"] += 1
	_dbg("begin_player_turn %d (first=%s)" % [_fight["turns"], first_turn])

	if not first_turn:
		_abilities.tick_cooldowns()
		_menu.refresh_display()
		for enemy in _enemies:
			if is_instance_valid(enemy) and not enemy.is_broken:
				enemy.select_intent()

	if _abilities.consume_free_basic():
		_free_basic = true

	for card in _cards:
		if is_instance_valid(card):
			card.set_targeted(false)
	_menu.reset_targeting()
	_menu.set_player_active(true)
	if _free_basic:
		_menu.set_tooltip("Chain reward — a free basic action. ↑ / ↓ to choose, Enter to select.")
	else:
		_menu.set_tooltip("Your move — ↑ / ↓ to choose an action, Enter to select.")

func _on_action_confirmed(action_id: String, target_index: int) -> void:
	_dbg("on_action_confirmed: %s -> %d (fight_over=%s)" % [action_id, target_index, _fight_over])
	if _fight_over:
		return
	# target_index == -1 means a self / queue action — it resolves with no enemy.
	var target: EnemyController = _enemies[target_index] \
		if target_index >= 0 and target_index < _enemies.size() else null
	if target_index >= 0 and not is_instance_valid(target):
		_dbg("target %d invalid — re-enabling input" % target_index)
		_menu.set_tooltip("That enemy has fallen — choose another target.")
		_menu.set_player_active(true)
		return

	if action_id == "basic":
		var was_free := _free_basic
		_free_basic = false
		await _do_basic(target)
		await _after_action(was_free or _abilities.consume_shortcut())
	else:
		if not await _do_ability(action_id, target):
			_menu.set_player_active(true)
			return
		await _after_action(_abilities.consume_shortcut())

func _do_basic(target: EnemyController) -> void:
	var primary:   String = _menu.stance_queue.get_primary()
	var secondary: String = _menu.stance_queue.get_secondary()
	if primary == "executioner":
		_dbg("do_basic: attack anim start")
		_princess.playAnimation("attack")
		await _princess.hit_landed
		_dbg("do_basic: hit landed")
		_abilities.execute_basic(primary, secondary, target)
		screen_shake()
		await _princess.attack_finished
		_dbg("do_basic: attack anim finished")
	else:
		_abilities.execute_basic(primary, secondary, target)
		await get_tree().create_timer(0.4).timeout

func _do_ability(action_id: String, target: EnemyController) -> bool:
	var slot: int = ABILITY_SLOTS.get(action_id, -1)
	if slot < 0:
		return false
	var ab: Dictionary = _menu.get_equipped_ability(slot)
	if ab.is_empty():
		_dbg("do_ability: slot %d empty" % slot)
		_menu.set_tooltip("Nothing equipped in that slot.")
		return false
	if not _abilities.is_ready(slot):
		_dbg("do_ability: %s on cooldown" % ab.get("name", ""))
		_menu.set_tooltip("%s is still on cooldown." % ab.get("name", "Ability"))
		return false
	var mismatch: String = AbilitySystem.get_mismatch(
		ab.get("stance_tag", ""), _menu.stance_queue.get_primary())
	if mismatch == "opposite":
		_dbg("do_ability: %s opposite-stance locked" % ab.get("name", ""))
		_menu.set_tooltip("%s — opposite stance. She can't reach it now." % ab.get("name", ""))
		return false

	_abilities.execute_ability(ab["id"], target, mismatch, slot)
	_menu.refresh_display()
	await get_tree().create_timer(0.4).timeout
	return true

func _after_action(extra_action: bool) -> void:
	_dbg("after_action (extra=%s, pending_breaks=%d)" % [extra_action, _pending_breaks.size()])
	await _resolve_breaks()
	if _check_victory():
		return

	if extra_action:
		for card in _cards:
			if is_instance_valid(card):
				card.set_targeted(false)
		_menu.reset_targeting()
		_menu.set_player_active(true)
		_menu.set_tooltip("A free action — press the advantage.")
		return

	if not _abilities.consume_edict():
		_menu.auto_cycle()

	await _enemy_phase()

func _enemy_phase() -> void:
	_dbg("enemy_phase begin")
	var player_died: bool = await _enemy_turns.run(_enemies)
	_dbg("enemy_phase end (player_died=%s fight_over=%s)" % [player_died, _fight_over])
	if player_died or _fight_over:
		return
	# Counter-Control brace can break morale during the enemies' own turn
	await _resolve_breaks()
	if _check_victory():
		return
	_begin_player_turn()

func _resolve_breaks() -> void:
	if _pending_breaks.is_empty():
		return
	_dbg("resolve_breaks: %d pending" % _pending_breaks.size())
	await _break_system.handle_pending(_pending_breaks, _enemies)
	_dbg("resolve_breaks done")

# ── Card placement ────────────────────────────────────

const CARD_MARGIN: float = 12.0  # keep cards off the screen edges

# Centres a card horizontally over its enemy, sitting just above the sprite.
func _anchor_card(card: EnemyCard, enemy: EnemyController) -> void:
	if not is_instance_valid(card) or not is_instance_valid(enemy):
		return

	var anchor: Vector2 = enemy.get_card_anchor()
	var pos := Vector2(anchor.x - card.size.x * 0.5, anchor.y - card.size.y)

	# Clamp inside the viewport so an enemy near an edge doesn't push its card
	# off-screen.
	var view: Vector2 = get_viewport_rect().size
	pos.x = clampf(pos.x, CARD_MARGIN, max(CARD_MARGIN, view.x - card.size.x - CARD_MARGIN))
	pos.y = clampf(pos.y, CARD_MARGIN, max(CARD_MARGIN, view.y - card.size.y - CARD_MARGIN))

	card.global_position = pos
	card.pivot_offset    = card.size / 2.0

# ── Enemy signal handlers ─────────────────────────────

func _on_enemy_hp_changed(current: float, maximum: float, enemy: EnemyController, card: EnemyCard) -> void:
	var id: int = enemy.get_instance_id()
	var delta: float = _last_hp.get(id, current) - current
	if delta > 0.0:
		_fight["damage_dealt"] += delta
	_last_hp[id] = current
	if is_instance_valid(card):
		card.update_hp(current, maximum)

func _on_threshold_crossed(pct: int, enemy: EnemyController) -> void:
	var line: String = enemy.definition.dialogue_lines.get("threshold_%d" % pct, "")
	if line != "":
		_menu.show_dialogue(line, enemy.definition.enemy_name)

func _on_morale_broken(enemy: EnemyController) -> void:
	_dbg("morale_broken: %s" % enemy.definition.enemy_name)
	_fight["morale_breaks"] += 1
	_pending_breaks.append(enemy)

func _on_enemy_died(slot: int) -> void:
	_dbg("enemy died: slot %d" % slot)
	_enemies[slot] = null
	if is_instance_valid(_cards[slot]):
		_cards[slot].mark_dead()   # the target cursor skips dead cards
	_abilities.on_enemy_killed()

# ── Player signal handlers ────────────────────────────

func _on_player_hit(amount: float) -> void:
	_fight["damage_taken"] += amount
	_princess.flash_hit()
	screen_shake(4.0, 0.25)

func _on_player_died() -> void:
	if _fight_over:
		return
	_fight_over = true
	_menu.set_player_active(false)
	GameState.log_fight(_fight)
	await get_tree().create_timer(1.0).timeout
	fail_node()

# ── Resolution ────────────────────────────────────────

func _check_victory() -> bool:
	for enemy in _enemies:
		if is_instance_valid(enemy):
			return false
	_end_fight_victory()
	return true

func _end_fight_victory() -> void:
	if _fight_over:
		return
	_fight_over = true
	_menu.set_player_active(false)
	GameState.log_fight(_fight)
	GameState.current_node["memoir_entry"] = "The gate stands unwatched now. Two more faces she will not bother to remember."
	await get_tree().create_timer(1.2).timeout
	complete_node()
