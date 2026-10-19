# CODE_MAP.md

Function-level reference for every script in Cindertrail. Generated 2026-09-27 against 30 scripts / 3,547 lines of GDScript.

`CLAUDE.md` describes the architecture and intent. This file describes what the code actually contains: every class, signal, constant, state variable and function, with its signature.

**Conventions used below**
- `_leading_underscore` = private by convention (GDScript has no access modifiers).
- "Called by" lists the only real call sites, not the declaration.
- ⚠️ marks a discrepancy between this map and the design, or a gap worth knowing about.

---

## Layer overview

| Layer | Scripts | Role |
|---|---|---|
| **Autoload** | `game_state.gd` | Global progression + scene-to-scene data bus |
| **Data resources** | `EnemyDefinition.gd`, `enemy_action.gd`, `EnemyPassive.gd` | Pure data, no behaviour |
| **Combat model** | `player_state.gd`, `stance_state.gd` | `RefCounted` models, emit `changed` signals |
| **Combat systems** | `ability_system.gd`, `enemy_turn_system.gd`, `morale_break_system.gd` | `Node`s added as children by the node script |
| **Combat actors** | `enemy_controller.gd`, `enemy_group.gd`, `princess.gd` | Scene-tree combatants |
| **UI** | `battle_menu.gd`, `action_panel.gd`, `stance_panel.gd`, `stance_queue.gd`, `stance_pill.gd`, `player_panel.gd`, `enemy_card.gd` | Pure renderers + input |
| **VFX** | `vfx/enemy_juice.gd` | Tween/shader driver for enemy sprites |
| **Node scripts** | `zone1_node.gd`, `node_1_1.gd`, `node_1_3.gd` | Drive combat logic per level |
| **Flow screens** | `title_screen.gd`, `intro.gd`, `memoir.gd`, `game_over_screen.gd`, `zone_1.gd`, `DialogueController.gd` | Non-combat scenes |
| **Test** | `headless_test.gd` | 26 assertions, runs without a renderer |

**The dependency rule that holds everywhere:** node scripts own combat logic and call down into systems and UI. UI never calls node scripts — it emits signals. Systems never touch the scene tree except through the `combat_panel` reference they're handed.

---

# Autoload

## `Scripts/game_state.gd` — `GameState` (autoload, `extends Node`)

Registered in `project.godot` as `GameState="*res://Scripts/game_state.gd"`.

**State**
```gdscript
var wit, poise, fervor, resolve : int = 0    # player stats
var last_fight:      Dictionary              # damage_dealt/taken, morale_breaks, authority_uses, turns
var current_node:    Dictionary              # scene-chain bus: "id", "memoir_entry"
var unlocked_nodes:  Array[String] = ["1-1"]
var current_zone:    int = 1                 # ⚠️ read by nothing
var equipped_abilities: Array                # 4 ids; only 3 slots exist, only 2 are wired
```

**Functions**
| Signature | Purpose |
|---|---|
| `log_fight(data: Dictionary) -> void` | Assigns `last_fight`. Called at the end of every fight by the node script. |
| `unlock_next_node() -> void` | Splits `current_node["id"]` on `-`, increments, appends. ⚠️ Unbounded — clearing 1-5 appends `"1-6"`, which no scene exists for. |
| `spend_stat_point(stat: String) -> void` | `match` on stat name, `+= 1`. Called by `memoir._display()`. |
| `get_stat(stat: String) -> int` | ⚠️ **Dead — zero call sites.** |

**Where the four stats actually feed combat** (this is the real progression system):
- `fervor` → `ability_system.gd:227` — `STRIKE_BASE_DMG + fervor * 2.0`
- `resolve` → `player_state.gd:34` — `BASE_HP + resolve * 8.0`
- `poise` → `player_state.gd:79` — `dmg *= (1.0 - poise * 0.04)`
- `wit` → `node_1_3.gd:101,107` — passed to `EnemyCard.update_intent()` for intent visibility

⚠️ No XP or level field exists anywhere in the codebase, despite CLAUDE.md promising "levels 1–30, kill-based XP".

---

# Data resources

## `Resources/EnemyDefinition.gd` — `class_name EnemyDefinition extends Resource`

All enemy data in one resource. Four instances live in `Resources/Enemies/def_*.tres`.

**Exports:** `enemy_name: String`, `tier: String` (grunt/elite/boss), `max_hp: float`, `max_morale: float`, `morale_regen_per_turn: float`, `actions: Array`, `dialogue_lines: Dictionary`, `passives: Array`

| Signature | Purpose |
|---|---|
| `roll_intent(current_morale: float) -> EnemyAction` | Weighted random pick from `actions`, filtered by each action's `morale_threshold`. The only behaviour on any resource class. |

## `Resources/enemy_action.gd` — `class_name EnemyAction extends Resource`

**Exports only, no functions:** `action_name`, `ap_cost: int`, `damage_value: float`, `morale_damage: float`, `vague_icon: Texture2D`, `clear_icon: Texture2D`, `damage_preview_text: String`, `base_weight: float`, `morale_threshold: float`

## `Resources/EnemyPassive.gd` — `class_name EnemyPassive extends Resource`

**Exports only, no functions:** `trigger_stance: String`, `effect: String`, `value: float`, `description: String`

⚠️ **No system reads this class.** All four enemy definitions carry passives (8 total: `iron_training`, `stand_firm`, `flanking`, `unshakeable`, `counterforce`, `iron_command`, `relentless`) and `grep -rn passive Scripts/` returns zero hits. The data is authored; nothing applies it.

---

# Combat model

## `Scripts/player_state.gd` — `class_name PlayerState extends RefCounted`

The player's entire combat state. Owned by the node script, injected into `BattleMenu`.

**Signals:** `hp_changed(current, maximum)` · `damage_taken(amount)` · `player_died` · `aegis_fired(stored)` · `crest_changed(current)`

**Constants:** `BASE_HP = 100.0` · `BRACE_REDUCTION = 0.50` · `AMB_SOV_REDUCTION = 0.30` · `RETALIATE_DAMAGE = 8.0` · `BRACE_MORALE_PUNISH = 10.0` · `MAX_CREST = 5`

**State:** `hp` · `stances: StanceState` · `crest: int` · and six turn-buff flags: `bracing`, `brace_morale_punish`, `brace_retaliates`, `ambassador_defense`, `royal_aegis_active`, `royal_aegis_stored`

| Signature | Purpose |
|---|---|
| `max_hp() -> float` | `BASE_HP + GameState.resolve * 8.0` |
| `reset() -> void` | Full HP, zero crest, clear all buffs. Called once at fight start. |
| `take_damage(amount: float) -> void` | Subtract, clamp at 0, emit `hp_changed` + `damage_taken`, emit `player_died` at 0. |
| `heal(amount: float) -> void` | Add, clamp at `max_hp()`. |
| `add_crest(amount: int) -> void` | Clamped to `MAX_CREST`, emits `crest_changed`. |
| `spend_crest(amount: int) -> bool` | Returns false and spends nothing if short. Authority costs 3. |
| `apply_incoming(raw: float, attacker: EnemyController) -> float` | **The damage pipeline**, in order: Royal Aegis intercept (stores `raw`, emits `aegis_fired`, **returns 0.0 — a full negation, not a reduction**), then multiplicative brace 50% → ambassador 30% → poise 4%/point, then the two on-hit counters (`brace_morale_punish` → `attacker.take_morale_damage(10)`, `brace_retaliates` → `attacker.take_damage(8)`), both guarded by `is_instance_valid`. |
| `clear_turn_buffs() -> void` | Clears the per-turn flags, leaves Aegis. |
| `clear_all_buffs() -> void` | Clears everything including Aegis. |

## `Scripts/stance_state.gd` — `class_name StanceState extends RefCounted`

Two-slot stance model. `BattleMenu.stance_queue` is a getter onto `player_state.stances`.

**Signal:** `changed(primary, secondary)` — drives the `StanceQueue` renderer
**Const:** `STANCES = ["sovereign", "ambassador", "executioner"]`
**State:** `_queue: Array[String]` — index 0 is Primary, index 1 is Secondary

| Signature | Purpose |
|---|---|
| `cycle() -> void` | Promotes Secondary → Primary, rolls a new different Secondary. Called every action. |
| `force_primary(stance: String) -> void` | Authority only. Re-rolls Secondary if it would collide. |
| `swap_secondary() -> void` | Re-rolls Secondary only. Called by `_gaslight()`. |
| `set_stances(primary, secondary) -> void` | Direct assignment, used by tutorials. |
| `get_primary() -> String` / `get_secondary() -> String` | Accessors. |
| `_pick_except(excluded: String) -> String` | Random stance that isn't `excluded`. |
| `_emit() -> void` | Fires `changed`. |
| `randomize_start() -> void` | ⚠️ **Dead — zero call sites.** |

Both invariants are covered by `headless_test.gd` over 500 iterations.

---

# Combat systems

## `Scripts/ability_system.gd` — `class_name AbilitySystem extends Node`

Single owner of ability cooldowns, the three basic actions with their six combo variants, and the chain/rhythm reward. Added as a child of the node script.

**Signal:** `crest_gained(amount: int)`
**Injected:** `player_state: PlayerState`, `combat_panel` (the `BattleMenu`)
**State:** `_cooldowns: Array[int]` (3) · `equipped: Array` (3 dicts) · `_clean_cut_ready` · `_edict_active` · `_shortcut_active` · `_chain_count` · `_last_rhythm_tag` · `_free_basic_next_turn`
**Constants:** `COOLDOWN_BY_TYPE` · `STRIKE_BASE_DMG = 20.0` · `ROYAL_AEGIS_MAX_MULT = 1.50` · `UNSETTLE_MORALE_DMG = 15.0` · `UNSETTLE_BONUS_HP = 15.0` · `STRIKE_HEAL_RATIO = 0.40` · `STRIKE_MORALE_SIDE = 10.0`

**Public**
| Signature | Purpose |
|---|---|
| `static get_mismatch(ability_stance, primary_stance) -> String` | Returns `"none"` / `"adjacent"` / `"opposite"`. Called statically from `BattleMenu` and the node script. |
| `reset() -> void` | Clears cooldowns and all one-shot flags. |
| `tick_cooldowns() -> void` | Decrements all three. Called at the top of each player turn. |
| `is_ready(slot: int) -> bool` | Cooldown is zero. |
| `get_cooldown_remaining(slot: int) -> int` | For the UI badge. |
| `reduce_cooldown(slot: int, by: int = 1) -> void` | Chain reward. Called from `_process_chain()`. |
| `on_enemy_killed() -> void` | Arms Clean Cut's reset. |
| `execute_basic(primary, secondary, target) -> void` | Dispatches to `_do_brace` / `_do_unsettle` / `_do_strike` by Primary. |
| `execute_ability(id, target, mismatch = "none", slot = -1) -> void` | Dispatches by id, halves effect on `"adjacent"`, applies cooldown, runs chain logic. |
| `consume_edict() -> bool` | One-shot: skips the stance cycle this turn. |
| `consume_shortcut() -> bool` | One-shot: grants an extra action now. |
| `consume_free_basic() -> bool` | One-shot: free basic next turn. |

**Basic actions — the six combo variants** (Primary decides the action, Secondary shapes it)
| Signature | Variants |
|---|---|
| `_do_brace(secondary) -> void` | Sovereign. + Ambassador = attacker loses Morale on hit. + Executioner = auto-retaliate 8. |
| `_do_unsettle(secondary, target) -> void` | Ambassador. + Sovereign = also raises defense. + Executioner = bonus HP damage on threshold cross. |
| `_do_strike(secondary, target) -> void` | Executioner. + Sovereign = heal 40% dealt. + Ambassador = also deals Morale damage. |

**Abilities** — `_edict_of_delay(mult)` · `_royal_aegis(mult)` · `_gaslight(mult)` · `_silver_tongue(target, mult)` · `_the_shortcut(mult)` · `_clean_cut()`. Each takes a `mult` that is `0.5` on an adjacent-stance mismatch.

**Internals:** `_apply_cooldown(slot)` · `_process_chain(rhythm_tag, slot)` · `_morale_crossed_threshold(before, after, max_morale) -> bool`

## `Scripts/enemy_turn_system.gd` — `class_name EnemyTurnSystem extends Node`

**Injected via `init(ps: PlayerState, cp) -> void`**
**Constants:** `ERRATIC_MISS_CHANCE = 0.30` · `TELEGRAPH_TIME = 0.30` · `IMPACT_TIME = 0.10` · `RECOVER_TIME = 0.45`

| Signature | Purpose |
|---|---|
| `run(active_enemies: Array[EnemyController]) -> bool` | `await`s the whole enemy phase — telegraph, hesitate skip, erratic miss roll, damage, recover — for each living enemy. **Returns true if the player died.** |
| `_on_aegis_fired(stored: float) -> void` | Royal Aegis intercept handler; sets `_aegis_blocked_this_hit`. |

## `Scripts/morale_break_system.gd` — `class_name MoraleBreakSystem extends Node`

**Injected:** `combat_panel`

| Signature | Purpose |
|---|---|
| `handle_pending(pending, active_enemies) -> void` | Drains the node script's `_pending_breaks` queue, one sequence each. Supports chain-breaks. |
| `_do_sequence(broken, active_enemies) -> void` | Puts `BattleMenu` in break mode, `await`s the player's pick, executes, kills the broken enemy. |
| `_execute(action, target_idx, source, active_enemies) -> void` | Applies the seized action to the chosen target. |
| `_all_dead(active_enemies) -> bool` | Early-out guard. |

---

# Combat actors

## `Scripts/enemy_controller.gd` — `class_name EnemyController extends Node2D`

One per enemy scene. All data comes from the `definition` export wired in the Inspector.

**Export:** `definition: EnemyDefinition`
**Signals:** `hp_changed(current, maximum)` · `morale_changed(current, maximum)` · `intent_selected(action)` · `threshold_crossed(threshold_pct)` (75/50/25) · `morale_broken` · `died`
**State:** `current_hp` · `current_morale` · `current_intent` · `morale_damage_multiplier` · `is_hesitating` · `intent_exposed` · `is_erratic` · `is_broken` · `is_dying` · three `_threshold_*_hit` latches · `sprite: AnimatedSprite2D` · `juice: EnemyJuice`
**Const:** `CARD_GAP = 28.0`

| Signature | Purpose |
|---|---|
| `select_intent() -> void` | `definition.roll_intent()`, stores it, emits `intent_selected`. |
| `take_damage(amount: float) -> void` | Subtract, clamp, emit `hp_changed`, call `die()` at 0. |
| `take_morale_damage(amount: float) -> void` | Applies `morale_damage_multiplier`, emits `morale_changed`, then checks thresholds. |
| `_check_morale_thresholds() -> void` | Latches 75/50/25 once each and emits `threshold_crossed`; emits `morale_broken` at 0. |
| `get_break_actions() -> Array` | The moveset the player seizes on BREAK. |
| `tick_morale_regen() -> void` | Applies `definition.morale_regen_per_turn`. |
| `restore_morale(amount: float) -> void` | Clamped add. |
| `die() -> void` | Sets `is_dying`, **emits `died` before the animation** so the turn system skips it, then plays the death VFX and frees the node. |
| `get_card_anchor() -> Vector2` | Where the floating `EnemyCard` sits. |
| `_cache_card_anchor() -> void` | Computes it once from the sprite's rect. |
| `play_telegraph(dir = -1.0)` / `play_attack(dir = -1.0)` | Delegate to `juice`. |
| `_stagger(intensity: float) -> void` | Hit reaction. |

The death ordering here is deliberate and covered by four separate assertions in `headless_test.gd`.

## `Scripts/enemy_group.gd` — `class_name EnemyGroup extends Node2D`

**Const:** `MAX_ENEMIES = 3`

| Signature | Purpose |
|---|---|
| `get_enemies() -> Array[EnemyController]` | Typed list of children. The node script's only way in. |

## `Scripts/princess.gd` — `class_name Princess extends Node2D`

**Signals:** `attack_finished` · `hit_landed` (fired mid-animation via an animation track, so damage lands on the visual impact frame)

| Signature | Purpose |
|---|---|
| `playAnimation(animation: String) -> void` | `"entrance"` / `"idle"` / `"attack"`. ⚠️ camelCase — the only non-snake_case function in the project. |
| `flash_hit() -> void` | Damage-taken flash. |
| `_trigger_hit() -> void` | Animation callback → emits `hit_landed`. |
| `_on_animation_finished(anim_name: StringName) -> void` | Emits `attack_finished`. |

---

# UI

## `Scripts/battle_menu.gd` — `class_name BattleMenu extends CanvasLayer`

757 lines, the largest script. **A pure UI/input layer — it holds no combat state.** It renders from an injected `PlayerState` and `AbilitySystem`; a default `PlayerState` is constructed inline so scripted tutorials work without injection.

**Signals:** `action_confirmed(action_id, target_index)` · `authority_used(stance)` · `break_confirmed(action, target_index)` · `dialogue_finished`

**Injected:** `player_state: PlayerState` (setter rebinds signals) · `ability_system: AbilitySystem`
**Getters:** `stance_queue -> StanceState` (shorthand for `player_state.stances`) · `stance_panel -> StancePanel`

**Constants:** `COMBAT_DEBUG = true` ⚠️ ships debug prints on · `ITEM_AUTHORITY = 3` · `SLOT_IDS = ["basic", "ab1", "ab2"]` ⚠️ only two ability slots · `STANCE_ORDER` · `CREST_PER_CYCLE = 1` · `BASIC_ACTIONS` · `COMBO_IDENTITIES` (the six named pairs) · `COMBO_DESCRIPTIONS` · `ABILITY_POOL` (all 6 abilities)

**Cursor / phase state:** `_phase` · `_action_cursor` (0–2 slots, 3 = Authority) · `_stance_cursor` · `selected_action` · `targeted_enemy` · `can_act` · `enemy_cards`
**Break state:** `_break_mode` · `_break_actions` · `_break_selected`
**Tutorial state:** `_tutorial_locked_actions` · `_tutorial_lock_authority`

**Public API — what node scripts call**
| Signature | Purpose |
|---|---|
| `apply_tutorial_config(config: Dictionary) -> void` | Keys: `hidden_actions`, `lock_authority`, `hint`. |
| `set_player_active(active: bool) -> void` | Master input gate. |
| `register_enemy_cards(cards: Array[EnemyCard]) -> void` | Wires targeting. Pass `[]` for auto-target tutorials. |
| `update_hp(current, maximum) -> void` | Usually connected straight to `PlayerState.hp_changed`. |
| `set_tooltip(msg: String) -> void` | The bottom hint bar. |
| `auto_cycle() -> void` | Cycles the stance queue and adds Crest. |
| `gain_crest(amount: int) -> void` | |
| `enter_morale_break(actions: Array) -> void` | Swaps the action panel for the seized moveset. |
| `exit_morale_break() -> void` | |
| `refresh_display() -> void` | Full re-render. Call after mutating state directly. |
| `show_dialogue(text, speaker = "") -> void` | Non-blocking bark in the dialogue bar. |
| `focus_action_btn(slot)` / `unfocus_action_btn(_slot)` | Tutorial cursor control. |
| `reset_targeting() -> void` | |
| `target_enemy(index: int) -> void` | Also the `card_clicked` handler. |
| `select_action(id: String) -> void` | |
| `force_stance(stance: String) -> void` | Authority. Spends 3 Crest, emits `authority_used`. |
| `get_equipped_ability(slot: int) -> Dictionary` | |
| `show_chain_feedback(count: int, tag: String) -> void` | |
| `flash_enemy_break(index: int) -> void` | |

**Input** — `_unhandled_key_input(event)` is the single entry point:

| Key | Action |
|---|---|
| Z / X / C | Basic / ability 1 / ability 2 |
| Q / W / E | Target enemy 1 / 2 / 3 |
| A | Open Authority submenu |
| 1 / 2 / 3 | Force stance (Authority open) |
| ↑ / ↓ | Move action cursor |
| Enter | Confirm |
| Escape | Close Authority |

**Internals:** `_action_items()` · `_move_action_cursor(step)` · `_select_current_item()` · `_action_needs_target(id)` · `_live_targets()` · `_enter_target_phase()` · `_move_target_cursor(step)` · `_highlight_target()` · `_back_to_action_phase()` · `_refresh_cursor()` · `_refresh_stance_cursor()` · `_move_stance_cursor(step)` · `_preview_current_item()` · `_confirm()` · `_bind_player_state()` · `_unbind_player_state()` · `_on_crest_changed(current)` · `_on_stances_changed(primary, secondary)` · `_open_authority()` · `_close_authority()` · `_refresh_stance_display()` · `_load_equipped_abilities()` · `_setup_sfx()` · `_click_item(item)` · `_flash_action_btn(slot)` · `_dbg(msg)`

## `Scripts/action_panel.gd` — `class_name ActionPanel extends Control`

**Signals:** `basic_pressed()` · `ability_pressed(slot: int)` — ⚠️ documented as "slot 0–3" but only 0 and 1 can ever fire

| Signature | Purpose |
|---|---|
| `setup(equipped: Array) -> void` | Names the buttons from the loadout. |
| `refresh(states: Array) -> void` | Cooldowns and mismatch lockouts. |
| `get_btn(slot: int) -> Button` | |
| `show_cursor(idx: int) -> void` | Moves the focus cursor texture. |
| `set_slot_visible(slot: int, is_visible: bool) -> void` | Tutorial gating. |
| `is_slot_visible(item: int) -> bool` | |

⚠️ `_con3` (`AbilityContainer3`) is resolved in `@onready` and referenced in `_ability_containers`, but **there is no `Action3` button in the scene** — `_btn1` and `_btn2` are the only ability buttons. A third of `GameState.equipped_abilities` is unreachable.

## `Scripts/stance_panel.gd` — `class_name StancePanel extends Control`

Stance display plus the **blocking** dialogue widget used by tutorials.

**Signal:** `dialogue_finished`
**State:** `_dialogue_active` · `_is_typing` · `_skip_typing` · `_advance`

| Signature | Purpose |
|---|---|
| `begin_dialogue(lines: Array) -> void` | `await`able. Each line is `{text, speaker, portrait}`. Blocks input until done — this is what `node_1_1._say()` drives. |
| `dismiss_dialogue() -> void` | |
| `_show_line(text, portrait = null, speaker = "") -> void` | Typewriter effect. |
| `_unhandled_key_input(event)` | Skip / advance. |

## `Scripts/stance_queue.gd` — `class_name StanceQueue extends HBoxContainer`

Pure renderer driven by `StanceState.changed`.

**Exports:** `sovereign_icon`, `ambassador_icon`, `executioner_icon` (32×32)

| Signature | Purpose |
|---|---|
| `display(primary: String, secondary: String) -> void` | |
| `_get_icon(stance: String) -> Texture2D` | |

⚠️ A third pill (`pill_queued`) exists in `Scenes/stance_panel.tscn` and is hidden in `_ready()` — leftover from the earlier three-slot queue design.

## `Scripts/stance_pill.gd` — `class_name StancePill extends PanelContainer`

| Signature | Purpose |
|---|---|
| `set_stance(stance, role, icon_tex = null) -> void` | |

## `Scripts/player_panel.gd` — `class_name PlayerPanel extends Control`

| Signature | Purpose |
|---|---|
| `set_hp(current: float, max_hp: float) -> void` | |
| `set_crest(amount: int) -> void` | |
| `_build_crest_pips() -> void` | Builds `MAX_CREST` pip textures once. |
| `_on_bar_value_changed(value: float) -> void` | |

## `Scripts/enemy_card.gd` — `class_name EnemyCard extends PanelContainer`

Floating card above each enemy. Positioned by the node script on a `CardLayer`, not by a container.

**Signal:** `card_clicked(index: int)`
**State:** `enemy_name` · `is_dead` · `_index` · `_last_action` · `_last_wit` · `_executioner_mode` · `_is_broken`
**Colour constants:** `TIER_COLORS` · `CARD_BG` · `FRAME_SMOLDER` / `FRAME_FLARE` · `GLOW_SMOLDER` / `GLOW_FLARE` · `HP_FILL` / `HP_TRACK` · `MORALE_TRACK` / `MORALE_STEADY` / `MORALE_SHAKEN` / `MORALE_FAILING` / `MORALE_BROKEN` · `DISMISS_DELAY = 0.35` · `DISMISS_DURATION = 0.30`

| Signature | Purpose |
|---|---|
| `setup(definition: EnemyDefinition, index: int) -> void` | |
| `update_hp(current, _maximum) -> void` | Tweened. |
| `update_morale(current, maximum) -> void` | Tweened + recolours by percentage band. |
| `update_intent(action: EnemyAction, player_wit: int) -> void` | Wit decides vague vs. clear icon. |
| `set_executioner_mode(obscured: bool) -> void` | |
| `set_targeted(is_targeted: bool) -> void` | Ember frame flare. |
| `mark_dead() -> void` | Sets `is_dead` **immediately** so targeting skips it, then dismisses after a delay. |
| `set_broken() -> void` | Purple "Awaiting command" state. |
| `_apply_intent_display()` · `_set_default_style()` · `_flash(...)` · `_refresh_morale_color(pct)` · `_style_bar(...)` · `_set_fill(...)` · `_gui_input(event)` | Internals. |

Morale bands: >50% steady · 25–50% shaken · <25% failing · 0% broken.

---

# VFX

## `Scripts/vfx/enemy_juice.gd` — `class_name EnemyJuice extends RefCounted`

Tween + shader driver, constructed by `EnemyController._ready()` and held as `enemy.juice`.

**Const:** `SHADER_PATH = "res://Shaders/enemy_sprite.gdshader"` (exists) · `BOB_DISTANCE = 3.0` · `BOB_DURATION = 1.6` · `TELEGRAPH_LEAN = 10.0` · `LUNGE_DISTANCE = 46.0` · `RECOIL_DISTANCE = 14.0` · `STAGGER_SHAKE = 5.0` · `DEATH_DURATION = 0.75`

| Signature | Purpose |
|---|---|
| `_init(sprite: Node2D) -> void` | Caches rest transform, installs the `ShaderMaterial`. |
| `start_idle()` / `stop_idle()` | Looping bob. |
| `telegraph(dir = -1.0)` | Wind-up lean. |
| `lunge(dir = -1.0)` | Attack move. |
| `hit(dir = 1.0)` | Recoil. |
| `flash(strength = 1.0, attack = 0.06, decay = 0.22)` | White-out on damage. |
| `stagger(intensity = 1.0)` | Shake. |
| `set_morale_pct(pct: float)` | Feeds a shader uniform — visible morale state on the sprite. |
| `play_death()` | Dissolve. |
| `_ensure_material()` · `_set_param(name, value)` · `_set_flash(v)` · `_set_dissolve(v)` · `_kill(tw)` | Internals. |
| `set_identity(tint: Color, sprite_scale = 1.0)` | ⚠️ **Dead — zero call sites.** Intended for per-enemy visual differentiation; would be the cheap path to distinguishing the four enemies that currently share one sprite. |

Other shaders present: `Shaders/flamb.gdshader`, `Shaders/frame.gdshader`.

---

# Node scripts

## `Scripts/Zone1/zone1_node.gd` — `class_name Zone1Node extends Node2D`

Base class for every Zone 1 level. 23 lines.

**Export:** `node_id: String`

| Signature | Purpose |
|---|---|
| `complete_node() -> void` | Sets `GameState.current_node["id"]`, changes scene to `memoir.tscn`. |
| `fail_node() -> void` | Same, to `game_over_screen.tscn`. |
| `screen_shake(intensity = 6.0, duration = 0.35) -> void` | ⚠️ `get_node_or_null("Camera2D")` and **silently returns if absent**. 1-2's scene has no Camera2D. |

## `Scripts/Zone1/node_1_1.gd` — `extends Zone1Node` (124 lines)

Fully hand-scripted tutorial. Deliberately does **not** use the pluggable systems — it tracks `_player_hp` in a local float and hardcodes damage.

**Const:** `_PLAYER_MAX = 100.0` · `_STRIKE_DMG = 12.0` · `_ENEMY_DMG = 8.0` · `_HEAL_RATIO = 0.4`

| Signature | Purpose |
|---|---|
| `_ready()` | Forces executioner/sovereign, hides all abilities, locks Authority. |
| `_start_tutorial()` | Seven narrator lines, then arms the player. |
| `_arm_player()` | |
| `_say(texts: Array)` | Wraps `stance_panel.begin_dialogue()` with a Narrator speaker. |
| `_on_first_action(_action_id, _target)` | Strike → enemy lunge counterattack → two more narrator lines. |
| `_on_second_action(_action_id, _target)` | Scripted overkill: `take_damage(current_hp + 1.0)`. |
| `_on_enemy_died()` | `complete_node()` after 1s. |

## `Scripts/Zone1/node_1_3.gd` — `extends Zone1Node` (347 lines)

**The reference implementation.** The only node that runs the full pluggable combat loop. Everything in it is generic except four strings — which is why extracting a `BattleNode` base class from it is the highest-leverage refactor available.

**Const:** `ENEMY_CARD_SCENE` (preload) · `ABILITY_SLOTS = {"ab1": 0, "ab2": 1, "ab3": 2}` · `CARD_MARGIN = 12.0`
**Systems:** `_player: PlayerState` · `_abilities: AbilitySystem` · `_enemy_turns: EnemyTurnSystem` · `_break_system: MoraleBreakSystem`
**State:** `_enemies` (fixed slots, dead become `null` so Q/W/E stays stable) · `_cards` · `_pending_breaks` · `_last_hp` (instance id → hp, for damage tracking) · `_free_basic` · `_fight_over` · `_fight: Dictionary`

**Setup**
| Signature | Purpose |
|---|---|
| `_setup_systems()` | Constructs all four systems, injects cross-references, connects `PlayerState` signals to the menu, loads the ability loadout from `GameState`. |
| `_setup_enemies()` | Instantiates one `EnemyCard` per enemy, connects all six enemy signals, anchors each card. |
| `_relayout_cards()` / `_anchor_card(card, enemy)` | Cards float above their own enemy, clamped inside the viewport. Deferred because a card's width isn't known until its labels lay out. |

**Turn loop**
| Signature | Purpose |
|---|---|
| `_start_battle()` | Battle-start bark, then first player turn. |
| `_begin_player_turn(first_turn = false)` | Ticks cooldowns, rolls new intents, resets targeting, enables input. |
| `_on_action_confirmed(action_id, target_index)` | `target_index == -1` means a self/queue action. Guards against dead targets. |
| `_do_basic(target)` | Executioner path awaits `princess.hit_landed` so damage lands on the impact frame; other stances use a flat timer. |
| `_do_ability(action_id, target) -> bool` | Returns false (and re-enables input) on empty slot, cooldown or opposite-stance lock. |
| `_after_action(extra_action: bool)` | Resolves breaks → checks victory → grants extra action, or cycles stance and runs the enemy phase. |
| `_enemy_phase()` | Awaits `EnemyTurnSystem.run()`, then re-checks breaks (a Counter-Control brace can break morale during the enemies' own turn). |
| `_resolve_breaks()` | Drains `_pending_breaks` through `MoraleBreakSystem`. |

**Handlers:** `_on_enemy_hp_changed(current, maximum, enemy, card)` (also accumulates `damage_dealt`) · `_on_threshold_crossed(pct, enemy)` · `_on_morale_broken(enemy)` · `_on_enemy_died(slot)` · `_on_player_hit(amount)` · `_on_player_died()`
**Resolution:** `_check_victory() -> bool` · `_end_fight_victory()` — both guard on `_fight_over`

---

# Flow screens

## `Scripts/zone_1.gd` — `extends Node2D`

**Const:** `NODE_SCENES: Dictionary` (⚠️ hardcoded paths) · `NODE_ORDER = ["1-1".."1-5"]`

| Signature | Purpose |
|---|---|
| `_connect_node_buttons()` | Finds buttons by name `"1-1"`…`"1-5"`, sets `disabled` from `GameState.unlocked_nodes`. |
| `_on_node_pressed(id: String)` | Scene change. Silently returns on an unknown id. |

⚠️ Only toggles `disabled`, so a cleared node and a locked node look identically inert.

## `Scripts/memoir.gd` — `class_name Memoir extends CanvasLayer`

Post-fight stat screen. Reads `GameState.last_fight`, awards stats, routes back to the zone map.

| Signature | Purpose |
|---|---|
| `_display(entry_text: String)` | Falls back to *"She writes nothing of it…"* when no entry was set. |
| `_compute_earnings() -> Array[Dictionary]` | Five rules, deduplicated per stat, with a poise fallback so every fight awards something. |
| `_on_continue()` | `unlock_next_node()` → zone map. **The natural place to hook a disk save.** |
| `_clear_earnings()` · `_add_earning_label(text, subtext)` · `_refresh_stats()` | Rendering. |

⚠️ The thresholds are flat absolutes — `damage_taken > 15.0`, `turns >= 4`, `damage_dealt > 25.0` — so against an 85 HP boss all five rules fire at once.

## `Scripts/title_screen.gd` — `extends Node2D`

| Signature | Purpose |
|---|---|
| `_on_new_game()` | Fade → `intro.tscn`. |
| `_fade_out()` | Builds a `CanvasLayer` + `ColorRect` overlay at runtime. |
| `_style_button(btn: Button)` | All theming in code: SuperCursed font at 52px, gold `#D9A61A` hover with a 1px underline, hover SFX. **Reusable for a Continue button.** |

⚠️ No Continue button — `NewGameBtn` and `ExitBtn` only.

## `Scripts/intro.gd` — `extends Node2D`

Animated intro. Drives `DialogueController` over `Dialogue/intro.json`, routes to `zone_1.tscn` on `_on_node_dialogue_ended()`.

## `Scripts/game_over_screen.gd` — `class_name GameOverScreen extends CanvasLayer`

| Signature | Purpose |
|---|---|
| `_on_retry()` | Rebuilds the node path from `GameState.current_node["id"]` and retries **that same fight**, falling back to the zone map when the id is empty or `ResourceLoader.exists()` fails. One of the few places in the codebase that already guards a derived scene path — worth copying. |
| `_on_main_menu()` | Clears `current_node`, returns to the title. |

`menu_btn` is resolved with `get_node_or_null`, so the button is optional.

## `Scripts/DialogueController.gd` — `extends Node`

JSON-driven dialogue, used by the intro. **This is the pipeline to reuse for act outros.**

**Exports:** `label_path: NodePath` · `audioclick_path: NodePath` · `json_path: String`
**Signals:** `dialogue_ended` · `typing_finished`

| Signature | Purpose |
|---|---|
| `load_dialogue()` | Reads and parses the JSON; `push_error` on missing file or invalid JSON. |
| `show_current_line()` · `start_typing(text: String)` · `end_dialogue()` · `_input(event)` | |

---

# Test harness

## `headless_test.gd` / `headless_test.tscn`

Runs as a **scene**, not `--script`, so the `GameState` autoload is registered. Exits with code 1 on any failure.

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . headless_test.tscn
```

| Function | Asserts |
|---|---|
| `test_stance_cycle_invariant()` | 500 cycles keep primary ≠ secondary and the promotion rule holds. |
| `test_force_primary_never_collides()` | Authority re-rolls a colliding secondary. |
| `test_mismatch_rules()` | 5 assertions across all stance pairings. |
| `test_player_damage_reduction()` | Brace halves 20 → 10; `clear_turn_buffs()` restores. |
| `test_enemy_juice_lifecycle()` | 8 assertions on a live `GateWarden` scene, including that `died` fires *before* the death animation and the node stays valid during it. |
| `test_card_dismissal()` | `is_dead` is set immediately; the card frees after dismissal. |
| `test_card_anchoring()` | 4 assertions that cards track their own sprite. |
| `measure_card()` | ⚠️ **The one failing assertion:** `no dead vertical space (card 68 vs content 56)`. |
| `check(label, condition)` | Helper. |

**Current status: 25 passed, 1 failed.**

---

# Discrepancies found while mapping

Grouped by how much they cost you.

**Silent failures — no error, wrong behaviour**
1. `Zone1Node.screen_shake()` no-ops when a scene has no `Camera2D`. `Scenes/Zone1/1-2.tscn` has none.
2. `GameState.unlock_next_node()` mints `"1-6"` after 1-5; `zone_1.gd` has no entry for it, so the map shows nothing and reports nothing.
3. `zone_1.gd::_on_node_pressed()` returns silently on an unknown id.

**Authored but never executed**
4. `EnemyPassive` — 8 passives across 4 enemies, zero call sites in `Scripts/`.
5. `AbilityContainer3` — container exists, no button; the 3rd equipped ability is unreachable.
6. `EnemyJuice.set_identity()` — dead, and it's the cheap fix for four enemies sharing one sprite.
7. `StanceState.randomize_start()` — dead.
8. `GameState.get_stat()` — dead.
9. `GameState.current_zone` — declared, never read.
10. `pill_queued` in `stance_panel.tscn` — hidden in `_ready()`, leftover from the three-slot design.

**Design/code divergence**
11. No XP or level system exists, despite CLAUDE.md's "levels 1–30, kill-based XP". The four memoir stats already feed combat; this is a promise to delete, not build.
12. `ActionPanel.ability_pressed` is documented `slot: 0–3`; only 0 and 1 can fire.
13. `BattleMenu.COMBAT_DEBUG = true` — debug prints are on.
14. `node_1_1.gd` duplicates damage and HP logic instead of using `PlayerState`. Intentional for the tutorial, but it means the numbers there drift from the real ones.
15. `Princess.playAnimation()` is the only camelCase function in the codebase.

**Structural**
16. `node_1_3.gd` is generic apart from four strings, but is not a base class — so 1-4 and 1-5 would each need a copy.
17. No persistence layer anywhere. Zero `user://` references in `Scripts/`.
