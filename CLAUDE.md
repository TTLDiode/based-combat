# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Based Combat** ("Princess & The Knight") is a turn-based tactical RPG built in **Godot 4.6** (Forward Plus renderer, Jolt Physics). A princess secretly follows The Knight — not to save him, but to assassinate him before he reaches the dragon. The player spends 20+ hours believing it's a rescue mission; the finale reveals it was always an assassination. The game is PC-only with a keyboard-centric UI. 4 acts, levels 1–30, kill-based XP.

## Running the Project

Open in **Godot 4.6**. The main scene is `Scenes/combat_manager.tscn`. There is no build/lint/test CLI — all development happens inside the Godot editor.

To run: press **F5** (Run Project) or **F6** (Run Current Scene) in the editor.

## Architecture

### Scene / Script Pairing

Every `.tscn` in `Scenes/` has a corresponding `.gd` in `Scripts/`. Resources (pure data, no scene) live in `Resources/` as `.tres` files backed by scripts also in `Resources/`.

### Combat Flow

```
CombatManager (orchestrator)
  ├── spawns EnemyController instances (one per enemy)
  │     └── each uses EnemyData + MoraleProfile + IntentSet resources
  └── owns CombatPanel (UI/input layer)
        ├── StanceQueue → 3× StancePill (rotating stance display)
        ├── 3× ActionButton (basic / ability1 / ability2)
        └── EnemyCard nodes (registered dynamically per enemy)
```

**Turn loop** (CombatManager):
```
_begin_player_turn()   → roll enemy intents, set phase = PLAYER
_on_action_confirmed() → _execute_player_action()
                       → await 0.6s
                       → _run_enemy_turns()
                       → await 0.4s
                       → _begin_player_turn()
```

### Signal Architecture

```
EnemyController → morale_changed(current, maximum) → EnemyCard.update_morale()
EnemyController → intent_selected(action)          → EnemyCard.update_intent()
EnemyController → died                             → CombatManager._on_enemy_died()
EnemyCard       → card_clicked(index)              → CombatPanel.target_enemy()
CombatPanel     → action_confirmed(action, target) → CombatManager._on_action_confirmed()
CombatPanel     → authority_used(stance)           → CombatManager._on_authority_used()
```

### Stance System

`StanceQueue` keeps a fixed 3-slot rotating array: `["sovereign", "ambassador", "executioner"]`. **There is no manual cycle button.** Cycling is automatic every 2 turns — a 2-dot counter in the UI tracks this. `force_primary(stance)` is only accessible via Authority (costs 3 Crest). Primary and Secondary stances are simultaneously active; the third is queued.

The Secondary stance modifies the Primary's basic action (e.g. Executioner primary + Ambassador secondary: Strike also deals Morale damage). These 6 combinations each have a named combat identity.

### Ability System

Each stance has **2 active ability slots** equipped before battle or at save points (6 total equipped simultaneously). Ability cost types: Crest Gauge, HP cost, Stance lock, Cooldown turns. Some late abilities have preconditions (e.g. `Regicide` requires `Sentence` applied first). Dual-stance combo abilities unlock when specific stances are paired.

### Resource Data Layer

Game data is defined as Godot Resource subclasses and serialized as `.tres` files:

| Class | Purpose |
|---|---|
| `EnemyData` | Stats: name, max_hp, ap, base_damage, tier, kill_epitaph |
| `EnemyAction` | Action definition: damage, morale damage, AP cost, intent icons |
| `MoraleProfile` | Enemy psychology: thresholds at 75/50/25%, regen, visibility |
| `IntentSet` | Array of `IntentEntry`; `roll(morale%)` picks weighted action |
| `IntentEntry` | Links an `EnemyAction` to a weight and morale activation threshold |
| `loot_table.gd` | XP value and drop configuration |

### Keyboard Bindings (CombatPanel)

| Key | Action |
|---|---|
| Z / X / C | Select basic action / ability1 / ability2 |
| Q / W / E | Target enemy 1 / 2 / 3 |
| A | Open Authority submenu |
| 1 / 2 / 3 | Force stance (while Authority open) |
| Enter | Confirm action |
| Escape | Close Authority submenu |

### Morale System

Enemies have a Morale bar separate from HP. Thresholds trigger behaviors:
- **75%**: Hesitate (lose 1 action)
- **50%**: Expose intent (free Wit bonus)
- **25%**: Self-debuff / mistakes
- **0%**: BREAK — player selects one action from the enemy's own moveset and executes it on any target (including other enemies), then the enemy dies

**Morale bar colors:** >50% green, 25–50% amber, <25% red, broken purple ("Awaiting command").
**Visibility:** gated by Wit stat — low Wit shows a vague shadowed bar, high Wit shows full bar with percentage.

### Current Implementation Status

| Script | Status |
|---|---|
| `enemy_controller.gd` | ✅ Complete |
| `stance_pill.gd` | ✅ Complete |
| `combat_panel.gd` | In progress |
| `stance_queue.gd` | In progress |
| `action_button.gd` | In progress |
| `enemy_card.gd` | Not started |
| `combat_manager.gd` | Stubbed |

Notable stubs: `execute_intent()` has no damage/morale logic; player stats (Wit, Poise, Fervor, Resolve) are hardcoded (e.g. `_get_player_wit()` returns 3); ability effects not implemented; only one enemy resource exists (`Resources/Enemies/Knight1.tres`).

## File Conventions

- Scripts go in `Scripts/`, scenes in `Scenes/`, data resources in `Resources/`.
- Resource subclass scripts (EnemyData, IntentSet, etc.) live in `Resources/` alongside their `.tres` files.
- `.uid` files are auto-generated by Godot — do not edit manually.
