# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Based Combat** ("Princess & The Knight") is a turn-based tactical RPG built in **Godot 4.6** (Forward Plus renderer, Jolt Physics). A princess secretly follows The Knight — not to save him, but to assassinate him before he reaches the dragon. The game's central theme is the inescapable nature of desire: the dragon represents desire itself, the Knight succumbed to it, and the Princess — born from its consequence — pursues revenge, enforcing the same cycle she was born into. PC-only, keyboard-centric UI. 4 acts, levels 1–30, kill-based XP.

## Running the Project

Open in **Godot 4.6**. Main scene: `Scenes/title_screen.tscn`. There is no build/lint/test CLI — all development happens inside the Godot editor.

To run: **F5** (Run Project) or **F6** (Run Current Scene).

## Architecture

### Scene Flow

```
title_screen.tscn
  → intro.tscn               (animated intro, JSON dialogue via DialogueController)
  → Scenes/Zone1/zone_1.tscn (node select map)
    → Scenes/Zone1/1-1.tscn  (node scene, extends Zone1Node)
    → Scenes/Zone1/1-2.tscn  …
    → Scenes/Zone1/1-5.tscn
  → memoir.tscn              (post-node stat screen, routes back to zone_1)
  → game_over_screen.tscn    (on player death)
```

### Node Scene Pattern

Each Zone 1 node is a standalone scene that extends `Zone1Node`. All combat, dialogue, and logic for that node live in its own script.

```
Zone1Node (base class — Scripts/Zone1/zone1_node.gd)
  └── node_1_1.gd / node_1_2.gd / … (extends Zone1Node)
        ├── BattleMenu        ← UI controller (input, stances, actions, dialogue)
        │     ├── PlayerPanel  (HP bar, Crest pips)
        │     ├── StancePanel  (stance queue + blocking dialogue widget)
        │     └── ActionPanel  (4 action buttons with focus cursors)
        ├── EnemyGroup        ← container for EnemyController children
        └── Princess          ← character with animation signals
```

`Zone1Node.complete_node()` sets `GameState.current_node["id"]` and routes to `memoir.tscn`. Memoir calls `GameState.unlock_next_node()` then routes back to `zone_1.tscn`.

### Zone Map

`Scenes/Zone1/zone_1.tscn` / `Scripts/zone_1.gd` — renders the node select screen. Buttons are named `"1-1"` through `"1-5"`, disabled based on `GameState.unlocked_nodes`.

### BattleMenu

`Scripts/battle_menu.gd` (`class_name BattleMenu`) is the central UI controller for all combat nodes. It is **not** a combat orchestrator — it is a pure UI/input layer. Node scripts drive combat logic directly.

BattleMenu holds no combat state of its own. It renders from an injected `PlayerState` (stances, Crest, HP) and an injected `AbilitySystem` (cooldowns). A default `PlayerState` is created internally so scripted nodes (e.g. the 1-1 tutorial) work without injection; system-driven nodes assign `battle_menu.player_state = <their PlayerState>` and `battle_menu.ability_system = <their AbilitySystem>` during setup.

**Signals emitted:**
```
action_confirmed(action_id: String, target_index: int)
authority_used(stance: String)
break_confirmed(action: EnemyAction, target_index: int)
dialogue_finished
```

**Key public API:**
```
apply_tutorial_config(config: Dictionary)   — hide/lock actions for scripted nodes
set_player_active(active: bool)             — enable/disable input
register_enemy_cards(cards: Array[EnemyCard])
update_hp(current, maximum)
set_tooltip(msg: String)
auto_cycle()                                — advance stance queue + add Crest
gain_crest(amount: int)
enter_morale_break(actions: Array)
exit_morale_break()
```

**Keyboard bindings:**
| Key | Action |
|---|---|
| Z / X / C | Basic action / ability 1 / ability 2 |
| Q / W / E | Target enemy 1 / 2 / 3 |
| A | Open Authority submenu |
| 1 / 2 / 3 | Force stance (Authority open) |
| Enter | Confirm |
| Escape | Close Authority |

### Stance System

`StanceState` (`Scripts/stance_state.gd`, RefCounted) is the stance model: two active stances, Primary and Secondary. It is owned by `PlayerState.stances`; the `StanceQueue` widget (`Scripts/stance_queue.gd`) is a pure renderer driven by the model's `changed` signal. `BattleMenu.stance_queue` is a shorthand getter for `player_state.stances`.

Cycling is **automatic** (every action) — the Secondary is promoted to Primary and a random different stance becomes the new Secondary. There is no visible third/queued slot. `force_primary(stance)` is only accessible via Authority (costs 3 Crest).

The Secondary stance modifies the Primary's basic action (6 combinations, each with a named identity):

| Primary | Secondary | Identity | Basic Action Effect |
|---|---|---|---|
| Sovereign | Ambassador | Counter-Control | Brace — attacker loses Morale on hit |
| Sovereign | Executioner | Iron Bulwark | Brace — auto-retaliates 8 damage |
| Ambassador | Sovereign | Fortress | Unsettle — also raises defense this turn |
| Ambassador | Executioner | Burst Assassin | Unsettle — bonus HP damage if threshold crossed |
| Executioner | Sovereign | Escape Hatch | Strike — heals 40% of damage dealt |
| Executioner | Ambassador | Manipulator | Strike — also deals Morale damage |

### Ability System

`AbilitySystem` (`Scripts/ability_system.gd`) handles all ability execution logic. Used as a class reference — `AbilitySystem.get_mismatch()` is called statically from `BattleMenu`. Full ability list defined in `BattleMenu.ABILITY_POOL`.

**Mismatch rules:**
- Adjacent stance: ability usable at 50% effectiveness
- Opposite stance (sovereign ↔ executioner): ability locked

Only 2 ability slots are currently wired in the ActionPanel UI (X and C). The third container exists in the scene but has no button yet.

**Active abilities (6 in pool):**
| ID | Name | Stance | Cooldown |
|---|---|---|---|
| `edict_of_delay` | Edict of Delay | Sovereign | 2 |
| `royal_aegis` | Royal Aegis | Sovereign | 2 |
| `gaslight` | Gaslight | Ambassador | 2 |
| `silver_tongue` | Silver Tongue | Ambassador | 2 |
| `the_shortcut` | The Shortcut | Executioner | 2 |
| `clean_cut` | Clean Cut | Executioner | 3 |

### Enemy System

Each enemy is a **self-contained scene + one definition resource**:

- `Scenes/Enemies/<Name>.tscn` — Node2D root with `EnemyController` script, `AnimatedSprite2D`, and `IntentIconSprite`. The `definition` export is wired in the Inspector to the matching `.tres`.
- `Resources/Enemies/def_<name>.tres` — an `EnemyDefinition` resource with all data embedded (stats, morale, actions, passives, dialogue).

**Existing enemies (Zone 1):**

| Scene | Enemy | HP | Morale | Tier | Actions |
|---|---|---|---|---|---|
| `GateWarden.tscn` | Gate Warden | 25 | 30 | grunt | Strike (8 dmg) |
| `BarracksCohort.tscn` | Barracks Cohort | 38 | 45 | grunt | Strike / Coordinated Strike |
| `RoyalEnforcer.tscn` | Royal Enforcer | 55 | 70 | elite | Authoritative Command / Heavy Strike |
| `GateCaptain.tscn` | Gate Captain | 85 | 90 | boss | Measured Advance / Suppress / Command Strike |

To add a new enemy: create a scene in `Scenes/Enemies/`, create a `def_*.tres` in `Resources/Enemies/`, drop the `.tscn` path into a node scene's `EnemyGroup`.

### Signal Architecture

```
EnemyController → hp_changed(current, maximum)     → EnemyCard.update_hp()
EnemyController → morale_changed(current, maximum) → EnemyCard.update_morale()
EnemyController → intent_selected(action)          → EnemyCard.update_intent()
EnemyController → threshold_crossed(pct)           → node script
EnemyController → morale_broken                    → node script
EnemyController → died                             → node script

EnemyCard       → card_clicked(index)              → BattleMenu.target_enemy()

BattleMenu      → action_confirmed(id, target)     → node script
BattleMenu      → authority_used(stance)           → node script
BattleMenu      → break_confirmed(action, target)  → node script / MoraleBreakSystem
```

### Morale System

Enemies have a Morale bar separate from HP. Thresholds trigger behaviors:
- **75%**: Hesitate — lose 1 action next turn
- **50%**: Expose intent — full intent visible regardless of Wit
- **25%**: Erratic — 30% miss chance
- **0%**: BREAK — player seizes control for 1 turn, selects from enemy's moveset, executes on any target, then enemy dies

**Morale bar colors:** >50% green, 25–50% amber, <25% red, broken purple ("Awaiting command").

### Resource Data Layer

| Class | File | Purpose |
|---|---|---|
| `EnemyDefinition` | `Resources/EnemyDefinition.gd` | All enemy data: name, tier, hp, morale, actions, passives, dialogue |
| `EnemyAction` | `Resources/enemy_action.gd` | Action: damage, morale damage, AP cost, weight, morale threshold |
| `EnemyPassive` | `Resources/EnemyPassive.gd` | Passive: trigger stance, effect type, value |
| `EnemyDefinition.dialogue_lines` | Dictionary on EnemyDefinition | Enemy bark dialogue: keys "battle_start", "threshold_75/50/25" |

### GameState (Autoload)

`Scripts/game_state.gd` — accessible globally as `GameState`.

| Field | Purpose |
|---|---|
| `wit / poise / fervor / resolve` | Player stats |
| `last_fight: Dictionary` | Fight data written by node scripts, read by Memoir |
| `current_node: Dictionary` | Set before scene change; read by Memoir and narrative scenes |
| `unlocked_nodes: Array[String]` | Node IDs the player can access on the zone map |
| `equipped_abilities: Array` | 3 ability IDs loaded by BattleMenu |
| `current_zone: int` | Current zone number |

`unlock_next_node()` — derives next ID from `current_node["id"]` and appends it to `unlocked_nodes`.

### Pluggable Combat Systems

These scripts exist for use in fully-scripted combat nodes (1-2 onwards). Not used in the tutorial node (1-1).

| Script | Purpose |
|---|---|
| `Scripts/player_state.gd` | Player combat model (RefCounted): HP, stances (`StanceState`), Crest, all damage-reduction buffs, Royal Aegis |
| `Scripts/ability_system.gd` | All player ability execution logic; single owner of ability cooldowns |
| `Scripts/enemy_turn_system.gd` | Enemy turn loop: hesitate, erratic miss, Royal Aegis intercept |
| `Scripts/morale_break_system.gd` | Break sequence: player command seizure, chain-break support |

## Current Implementation Status

### Active Scripts

| Script | Status |
|---|---|
| `battle_menu.gd` | ✅ Complete — input, authority, break mode, dialogue, tutorial config, ability loadout |
| `action_panel.gd` | ✅ Complete |
| `stance_panel.gd` | ✅ Complete — stance display + blocking dialogue |
| `stance_queue.gd` | ✅ Complete |
| `stance_pill.gd` | ✅ Complete |
| `player_panel.gd` | ✅ Complete — HP bar, Crest pips |
| `enemy_controller.gd` | ✅ Complete |
| `enemy_card.gd` | ✅ Complete |
| `enemy_group.gd` | ✅ Complete |
| `princess.gd` | ✅ Complete — entrance / idle / attack animations with signals |
| `ability_system.gd` | ✅ Complete — all 3 basic actions with 6 combo variants; 6 abilities |
| `enemy_turn_system.gd` | ✅ Complete — hesitate / erratic miss / Royal Aegis intercept |
| `morale_break_system.gd` | ✅ Complete — break sequence, chain-break support |
| `player_state.gd` | ✅ Complete — HP, all damage-reduction buffs, turn-buff lifecycle |
| `zone_1.gd` | ✅ Complete — zone map, node button wiring |
| `zone1_node.gd` | ✅ Complete — base class, complete_node() → memoir |
| `node_1_1.gd` | ✅ Complete — fully scripted tutorial node |
| `memoir.gd` | ✅ Complete — auto stat gains from fight data, routes to zone map |
| `game_state.gd` | ⚠️ No disk persistence — all progression resets on quit |
| `title_screen.gd` | ✅ Complete |
| `intro.gd` | ✅ Complete |
| `game_over_screen.gd` | ✅ Complete |

### Zone 1 Nodes

| Node | Script | Status |
|---|---|---|
| 1-1 | `node_1_1.gd` | ✅ Fully scripted tutorial — teaches Strike + dual-stance |
| 1-2 | `zone1_node.gd` (base only) | ❌ Empty — planned as second tutorial (morale/abilities) |
| 1-3 | `node_1_3.gd` | ⚠️ Draft — first real battle (Gate Warden + Barracks Cohort) using the pluggable systems; pending in-editor review |
| 1-4 | `zone1_node.gd` (base only) | ❌ Empty — needs node script |
| 1-5 | `zone1_node.gd` (base only) | ❌ Empty — needs node script (Gate Captain boss) |

### Known Gaps

- Nodes 1-2 through 1-5 are empty stubs — need node scripts, enemy placement, and backgrounds wired in
- Enemy sprites all share `Guard_knight.png` placeholder — per-enemy art not yet created
- `game_state.gd` has no disk persistence — all progression lost on quit
- `EnemyPassive` resources are defined on the `.tres` definitions but no system applies them in combat yet
- Zone 1 map (`zone_1.tscn`) uses plain buttons — no map artwork wired yet

## File Conventions

- Scripts go in `Scripts/`, scenes in `Scenes/`, data resources in `Resources/`.
- Enemy definition scripts (`EnemyDefinition.gd`, `enemy_action.gd`, `EnemyPassive.gd`) live in `Resources/` alongside their `.tres` files.
- Enemy scenes go in `Scenes/Enemies/`, enemy definition resources in `Resources/Enemies/` with `def_` prefix.
- Zone 1 node scripts go in `Scripts/Zone1/`, scenes in `Scenes/Zone1/`.
- `.uid` files are auto-generated by Godot — do not edit or create them manually.
