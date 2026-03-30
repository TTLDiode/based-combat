class_name CombatManager
extends Node2D

const EnemyCardScene    = preload("res://Scenes/enemy_card.tscn")
const EnemyNodeScene    = preload("res://Scenes/enemy.tscn")
const GameOverScene     = preload("res://Scenes/game_over_screen.tscn")
const VictoryScene      = preload("res://Scenes/victory_screen.tscn")

@onready var combat_panel:  CombatPanel = $CombatPanel
@onready var enemy_spawner: Node2D      = $EnemySpawner

var _game_over_screen: GameOverScreen
var _victory_screen:   VictoryScreen

# ── Turn state ─────────────────────────────────────
enum TurnPhase { PLAYER, ENEMY, RESOLVING }
var phase: TurnPhase = TurnPhase.PLAYER

# ── Active enemies ──────────────────────────────────
var active_enemies: Array[EnemyController] = []
var _battle_epitaphs: Array[String] = []  # kill_epitaph per enemy slot

# ── Player state ─────────────────────────────────────
const PLAYER_MAX_HP: float = 100.0
var player_hp: float = PLAYER_MAX_HP
var battle_over: bool = false

# ── Test startup ────────────────────────────────────
func _ready() -> void:
	_game_over_screen = GameOverScene.instantiate()
	_victory_screen   = VictoryScene.instantiate()
	add_child(_game_over_screen)
	add_child(_victory_screen)

	var knight = load("res://Resources/Enemies/Knight1.tres") as EnemyData
	if knight:
		start_battle([knight])

# ── Battle entry point ──────────────────────────────
func start_battle(enemy_data_list: Array) -> void:
	battle_over = false
	player_hp = PLAYER_MAX_HP
	active_enemies.clear()
	_battle_epitaphs.clear()
	_clear_enemy_cards()

	var cards: Array = []

	for i in enemy_data_list.size():
		_battle_epitaphs.append(enemy_data_list[i].kill_epitaph)
		var enemy_node = EnemyNodeScene.instantiate() as EnemyController
		# set data BEFORE add_child so _ready() has valid resources
		enemy_node.data           = enemy_data_list[i]
		enemy_node.morale_profile = _load_morale(enemy_data_list[i])
		enemy_node.intent_set     = _load_intent(enemy_data_list[i])
		enemy_spawner.add_child(enemy_node)
		enemy_node.position = Vector2(i * -140.0, 0.0)  # spread left from spawner
		active_enemies.append(enemy_node)

		var card = EnemyCardScene.instantiate() as EnemyCard
		combat_panel.enemies_block.add_child(card)
		card.setup(enemy_node.data, enemy_node.morale_profile, i)
		card.card_clicked.connect(combat_panel.target_enemy)
		cards.append(card)

		enemy_node.morale_changed.connect(
			func(current, maximum): card.update_morale(current, maximum)
		)
		enemy_node.intent_selected.connect(
			func(action): card.update_intent(action, _get_player_wit())
		)
		# use .bind() to capture i and card by value, not by loop-variable reference
		enemy_node.died.connect(_on_enemy_died.bind(i, card))

	combat_panel.register_enemy_cards(cards)
	if not combat_panel.action_confirmed.is_connected(_on_action_confirmed):
		combat_panel.action_confirmed.connect(_on_action_confirmed)
	if not combat_panel.authority_used.is_connected(_on_authority_used):
		combat_panel.authority_used.connect(_on_authority_used)

	_begin_player_turn()

# ── Turn flow ───────────────────────────────────────
func _begin_player_turn() -> void:
	if battle_over:
		return
	phase = TurnPhase.PLAYER
	combat_panel.set_player_active(true)
	combat_panel.set_tooltip("Your turn — select an action.")
	for enemy in active_enemies:
		if is_instance_valid(enemy):
			enemy.select_intent()

func _on_action_confirmed(action_id: String, target_index: int) -> void:
	if phase != TurnPhase.PLAYER:
		return
	phase = TurnPhase.RESOLVING

	var target = active_enemies[target_index]
	if not is_instance_valid(target):
		phase = TurnPhase.PLAYER
		combat_panel.set_player_active(true)
		return
	_execute_player_action(action_id, target)

	await get_tree().create_timer(0.6).timeout
	await _run_enemy_turns()
	await get_tree().create_timer(0.4).timeout
	_begin_player_turn()

func _execute_player_action(action_id: String, target: EnemyController) -> void:
	match action_id:
		"basic":
			var stance = combat_panel.stance_queue.get_primary()
			match stance:
				"sovereign":
					combat_panel.set_tooltip("Brace — damage reduced this turn.")
				"ambassador":
					target.take_morale_damage(15.0)
					combat_panel.set_tooltip("Unsettle — %s loses Morale." % target.data.enemy_name)
				"executioner":
					target.take_damage(20.0)
					combat_panel.set_tooltip("Strike — hit %s for 20." % target.data.enemy_name)
		"ab1":
			combat_panel.set_tooltip("Iron Crown — damage reduced for 2 turns.")
		"ab2":
			combat_panel.set_tooltip("Royal Aegis — next hit negated.")

func _run_enemy_turns() -> void:
	phase = TurnPhase.ENEMY
	combat_panel.set_player_active(false)
	for enemy in active_enemies:
		if not is_instance_valid(enemy):
			continue
		combat_panel.set_tooltip("%s acts…" % enemy.data.enemy_name)
		if enemy.current_intent != null:
			player_hp = max(0.0, player_hp - enemy.current_intent.damage_value)
			combat_panel.update_hp(player_hp, PLAYER_MAX_HP)
			if player_hp <= 0.0:
				_on_battle_lost()
				return
		await get_tree().create_timer(0.8).timeout

func _on_authority_used(stance: String) -> void:
	pass

func _on_enemy_died(index: int, card: EnemyCard) -> void:
	active_enemies[index] = null
	card.modulate.a = 0.3
	if active_enemies.all(func(e): return e == null):
		var epitaph = _battle_epitaphs[0] if _battle_epitaphs.size() > 0 else ""
		_on_battle_won(epitaph)

func _on_battle_won(epitaph: String) -> void:
	battle_over = true
	combat_panel.set_player_active(false)
	await get_tree().create_timer(0.5).timeout
	_victory_screen.show_victory(epitaph)

func _on_battle_lost() -> void:
	battle_over = true
	combat_panel.set_player_active(false)
	await get_tree().create_timer(0.5).timeout
	_game_over_screen.show_defeat()

# ── Helpers ─────────────────────────────────────────
func _clear_enemy_cards() -> void:
	for child in combat_panel.enemies_block.get_children():
		child.queue_free()
	for child in enemy_spawner.get_children():
		child.queue_free()

func _get_player_wit() -> int:
	return 3

func _load_morale(data: EnemyData) -> MoraleProfile:
	var path = "res://Resources/Enemies/morale_%s.tres" % data.enemy_name.to_lower().replace(" ", "_")
	if ResourceLoader.exists(path):
		return load(path)
	return MoraleProfile.new()

func _load_intent(data: EnemyData) -> IntentSet:
	var path = "res://Resources/Enemies/intent_%s.tres" % data.enemy_name.to_lower().replace(" ", "_")
	if ResourceLoader.exists(path):
		return load(path)
	return IntentSet.new()
