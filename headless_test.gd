extends Node

# Throwaway harness proving combat logic can be exercised without a renderer.
# Runs as a scene (not --script) so the GameState autoload is registered.
# Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . headless_test.tscn

var _pass := 0
var _fail := 0

func _ready() -> void:
	test_stance_cycle_invariant()
	test_force_primary_never_collides()
	test_mismatch_rules()
	test_player_damage_reduction()
	await test_enemy_juice_lifecycle()
	await test_card_dismissal()
	await test_card_anchoring()
	await measure_card()
	print("\n%d passed, %d failed" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func check(label: String, condition: bool) -> void:
	if condition:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)


# Cycling must always leave a valid, non-equal Primary/Secondary pair.
func test_stance_cycle_invariant() -> void:
	print("\nStanceState.cycle() invariants")
	var s := StanceState.new()
	var ok := true
	for i in 500:
		var prev_secondary := s.get_secondary()
		s.cycle()
		if s.get_primary() != prev_secondary:           ok = false; break
		if s.get_primary() == s.get_secondary():         ok = false; break
		if not s.get_primary() in StanceState.STANCES:   ok = false; break
	check("500 cycles keep primary != secondary, promotion holds", ok)


# Authority forcing a stance must not produce a duplicated pair.
func test_force_primary_never_collides() -> void:
	print("\nStanceState.force_primary() collision")
	var ok := true
	for stance in StanceState.STANCES:
		var s := StanceState.new()
		s.set_stances("sovereign", stance)
		s.force_primary(stance)
		if s.get_primary() != stance or s.get_secondary() == stance:
			ok = false
	check("forcing a stance already in secondary rerolls secondary", ok)


# Adjacent = 50% effectiveness, opposite (sovereign <-> executioner) = locked.
func test_mismatch_rules() -> void:
	print("\nAbilitySystem.get_mismatch() rules")
	check("sovereign ability in sovereign stance -> none",
		AbilitySystem.get_mismatch("sovereign", "sovereign") == "none")
	check("sovereign ability in ambassador stance -> adjacent",
		AbilitySystem.get_mismatch("sovereign", "ambassador") == "adjacent")
	check("sovereign ability in executioner stance -> opposite",
		AbilitySystem.get_mismatch("sovereign", "executioner") == "opposite")
	check("executioner ability in sovereign stance -> opposite",
		AbilitySystem.get_mismatch("executioner", "sovereign") == "opposite")
	check("ambassador ability is never opposite",
		AbilitySystem.get_mismatch("ambassador", "sovereign") == "adjacent"
		and AbilitySystem.get_mismatch("ambassador", "executioner") == "adjacent")


# Bracing halves incoming damage.
func test_player_damage_reduction() -> void:
	print("\nPlayerState brace reduction")
	# Real pipeline: apply_incoming() computes reductions, take_damage() applies.
	var p := PlayerState.new()
	var before := p.hp
	p.bracing = true
	p.take_damage(p.apply_incoming(20.0, null))
	var taken := before - p.hp
	check("bracing halves 20 damage to 10 (took %.1f)" % taken,
		is_equal_approx(taken, 20.0 * PlayerState.BRACE_REDUCTION))

	# Buffs are turn-scoped — they must not leak into the next enemy turn.
	var q := PlayerState.new()
	q.bracing = true
	q.clear_turn_buffs()
	check("clear_turn_buffs() restores full damage",
		is_equal_approx(q.apply_incoming(20.0, null), 20.0))


# Drives a real enemy scene through damage, morale thresholds and death, to
# catch runtime errors in EnemyJuice that a compile check can't see.
func test_enemy_juice_lifecycle() -> void:
	print("\nEnemyJuice lifecycle (live GateWarden scene)")
	var scene := load("res://Scenes/Enemies/GateWarden.tscn") as PackedScene
	var enemy := scene.instantiate() as EnemyController
	add_child(enemy)
	await get_tree().process_frame

	check("juice attached on ready", enemy.juice != null)
	check("shader material installed", enemy.sprite.material is ShaderMaterial)

	enemy.take_damage(5.0)
	await get_tree().process_frame
	check("survives a non-fatal hit", not enemy.is_dying and enemy.current_hp > 0.0)

	# Drain morale past every threshold — each fires a stagger.
	enemy.take_morale_damage(enemy.definition.max_morale)
	await get_tree().process_frame
	check("morale drain to zero breaks without error", enemy.is_broken)

	# Array, not a bool — GDScript lambdas capture locals by value, so a
	# plain `died_fired = true` inside the callback would set a copy.
	var died_fired := [false]
	enemy.died.connect(func(): died_fired[0] = true)
	enemy.take_damage(9999.0)
	check("died emits on the killing blow, before the animation", died_fired[0])
	check("is_dying set so turn system skips it", enemy.is_dying)

	# Node must outlive the signal so play_death() has something to animate.
	check("node still valid during death animation", is_instance_valid(enemy))

	await get_tree().create_timer(EnemyJuice.DEATH_DURATION + 0.4).timeout
	check("node freed after death animation", not is_instance_valid(enemy))


# A defeated enemy's card must actually leave the screen, not just grey out.
func test_card_dismissal() -> void:
	print("\nEnemyCard dismissal on death")
	var card: EnemyCard = load("res://Scenes/enemy_card.tscn").instantiate()
	add_child(card)
	var def := load("res://Resources/Enemies/def_gate_warden.tres") as EnemyDefinition
	card.setup(def, 0)
	await get_tree().process_frame

	card.mark_dead()
	check("is_dead set immediately so targeting skips it", card.is_dead)
	check("card still present at the moment of death", is_instance_valid(card))

	# Calling twice must not start a second dismissal tween.
	card.mark_dead()

	var total := EnemyCard.DISMISS_DELAY + EnemyCard.DISMISS_DURATION + 0.5
	await get_tree().create_timer(total).timeout
	check("card freed after dismissal", not is_instance_valid(card))


# Cards sit above their own enemy, not in a fixed row.
func test_card_anchoring() -> void:
	print("\nEnemyCard anchoring to enemy position")
	var warden := load("res://Scenes/Enemies/GateWarden.tscn").instantiate() as EnemyController
	var cohort := load("res://Scenes/Enemies/BarracksCohort.tscn").instantiate() as EnemyController
	# Mirror the placements in 1-3.tscn, including the cohort's scaled root.
	warden.position = Vector2(1330, 595)
	cohort.position = Vector2(1567, 456)
	cohort.scale    = Vector2(2, 2)
	add_child(warden)
	add_child(cohort)
	await get_tree().process_frame

	var wa := warden.get_card_anchor()
	var ca := cohort.get_card_anchor()

	check("anchors are distinct per enemy", not wa.is_equal_approx(ca))
	# Each anchor must sit above its own sprite's centre, and the two enemies
	# have different local sprite offsets — so this catches a hardcoded offset.
	check("warden anchor is above its sprite", wa.y < warden.sprite.global_position.y)
	check("cohort anchor is above its sprite", ca.y < cohort.sprite.global_position.y)
	check("anchors track each sprite's own x",
		is_equal_approx(wa.x, warden.sprite.global_position.x)
		and is_equal_approx(ca.x, cohort.sprite.global_position.x))

	warden.queue_free()
	cohort.queue_free()


# The card used to force an 80px height against 56px of content — 24px of dead
# space at the bottom, because no VBox child expands to absorb the surplus.
# Height is content-driven now; this guards against a floor creeping back in.
const CARD_BORDER_ALLOWANCE: float = 4.0

func measure_card() -> void:
	print("\nEnemyCard vertical fit")
	var card: EnemyCard = load("res://Scenes/enemy_card.tscn").instantiate()
	add_child(card)
	var def := load("res://Resources/Enemies/def_barracks_cohort.tres") as EnemyDefinition
	card.setup(def, 0)

	# Longest intent the UI can show — autowrap on this label drives the height.
	var action := EnemyAction.new()
	action.action_name  = "Coordinated Strike"
	action.damage_value = 12.0
	card.update_intent(action, 3)
	await get_tree().process_frame
	await get_tree().process_frame

	var vbox: VBoxContainer = card.get_node("VBox")
	var content: float = vbox.get_combined_minimum_size().y
	var dead: float = card.size.y - content

	check("no dead vertical space (card %.0f vs content %.0f)" % [card.size.y, content],
		dead <= CARD_BORDER_ALLOWANCE)
	check("intent fits one line at this width (row %.0fpx)" % vbox.get_node("IntentRow").size.y,
		vbox.get_node("IntentRow").size.y <= 16.0)
	card.queue_free()
