extends Zone1Node

@onready var _menu:        BattleMenu = $BattleMenu
@onready var _enemy_group: EnemyGroup = $EnemyGroup
@onready var _princess:    Princess   = $Princess

var _enemy:     EnemyController
var _player_hp: float = 100.0

const _PLAYER_MAX: float = 100.0
const _STRIKE_DMG: float = 12.0
const _ENEMY_DMG:  float = 8.0
const _HEAL_RATIO: float = 0.4

func _ready() -> void:
	_princess.playAnimation("entrance")
	# Apply immediately — before BattleMenu's intro dialogue renders the first frame
	_menu.stance_queue.set_stances("executioner", "sovereign")
	_menu.refresh_display()
	_menu.apply_tutorial_config({
		"hidden_actions": ["ab1", "ab2", "ab3"],
		"lock_authority": true,
		"hint": "",
	})

	_start_tutorial.call_deferred()

func _start_tutorial() -> void:
	var enemies := _enemy_group.get_enemies()
	if enemies.is_empty():
		push_error("Node 1-1: no enemies in EnemyGroup")
		return
	_enemy = enemies[0]
	_enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	_enemy.select_intent()

	_menu.register_enemy_cards([])  # tutorial: no targeting UI, enemy is auto-targeted
	_menu.targeted_enemy = 0
	_menu.update_hp(_player_hp, _PLAYER_MAX)

	await _say([
		"Greetings",
		"That bar on the left is her health. As long as it holds, she stands. When it empties, she falls. There are no second chances.",
		"Those two things in the middle — those are her stances. Because she is a princess, she doesn't fight like a common soldier. She fights with royal qualities.",
		"Executioner is her edge. When she leads with it, her basic action is Strike — direct, efficient, no ceremony.",
		"Sovereign is her composure. When she leads with it, she Braces — reducing damage and holding the line.",
		"Ambassador is her influence. When she leads with it, she Unsettles — wearing down an enemy's resolve without necessarily drawing blood.",
		"Right now she leads with Executioner. The action panel on the right reflects that. Give it a try — press Enter to select Strike.",
	])

	_arm_player()

func _arm_player() -> void:
	_menu.set_tooltip("Enter — Strike")
	_menu.targeted_enemy = 0
	_menu.focus_action_btn(0)
	_menu.action_confirmed.connect(_on_first_action, CONNECT_ONE_SHOT)
	_menu.set_player_active(true)

func _say(texts: Array) -> void:
	var lines: Array = []
	for t: String in texts:
		lines.append({"text": t, "speaker": "Narrator", "portrait": null})
	await _menu.stance_panel.begin_dialogue(lines)

func _on_first_action(_action_id: String, _target: int) -> void:
	_menu.unfocus_action_btn(0)
	_menu.set_player_active(false)

	_princess.playAnimation("attack")
	await _princess.hit_landed
	_enemy.take_damage(_STRIKE_DMG)
	screen_shake()
	await _princess.attack_finished

	await get_tree().create_timer(0.2).timeout

	# Enemy counterattack — lunge toward princess, hit, return
	var origin := _enemy.position
	var lunge  := origin + Vector2(-90.0, 0.0)
	var tw_fwd := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw_fwd.tween_property(_enemy, "position", lunge, 0.12)
	await tw_fwd.finished

	_princess.flash_hit()
	_player_hp = maxf(0.0, _player_hp - _ENEMY_DMG)
	_menu.update_hp(_player_hp, _PLAYER_MAX)
	screen_shake(4.0, 0.25)
	_menu.set_tooltip("The guard strikes back — %.0f damage." % _ENEMY_DMG)

	var tw_back := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw_back.tween_property(_enemy, "position", origin, 0.2)
	await tw_back.finished

	await get_tree().create_timer(0.3).timeout

	await _say([
		"Two stances, not one. Executioner is the Primary — it decides what the action is. Sovereign follows as the Secondary — it shapes how the action lands.",
		"That first strike had no secondary influence. It was bare. Now the secondary is awake. Strike again — and feel what Sovereign carries through.",
	])

	_menu.set_tooltip("Strike again — feel the difference.")
	_menu.targeted_enemy = 0
	_menu.focus_action_btn(0)
	_menu.action_confirmed.connect(_on_second_action, CONNECT_ONE_SHOT)
	_menu.set_player_active(true)

func _on_second_action(_action_id: String, _target: int) -> void:
	_menu.unfocus_action_btn(0)
	_menu.set_player_active(false)

	_princess.playAnimation("attack")
	await _princess.hit_landed
	_enemy.take_damage(_enemy.current_hp + 1.0)
	screen_shake(9.0, 0.4)
	await _princess.attack_finished

	var heal := _STRIKE_DMG * _HEAL_RATIO
	_player_hp = minf(_PLAYER_MAX, _player_hp + heal)
	_menu.update_hp(_player_hp, _PLAYER_MAX)

func _on_enemy_died() -> void:
	await get_tree().create_timer(1.0).timeout
	complete_node()
