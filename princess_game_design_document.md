# 👑 Princess & The Knight — Game Design Document
> *A high fantasy epic turn-based RPG about a princess who kills.*

---

## 🧭 Overview

| Field | Detail |
|---|---|
| **Genre** | Turn-based RPG |
| **Tone** | High fantasy epic, violent, narrative-driven |
| **Platform** | PC only |
| **Engine** | Godot 4.6 |
| **Visual Style** | Pixel art + hand-drawn mix, side-scrolling 2D |
| **Scope** | 20+ hours, deep single playthrough |
| **Protagonist** | A princess with a sword (name revealed as plot beat) |
| **Objective** | Reach The Knight — to kill him, not save him |
| **Core Narrative Hook** | The game constantly frames the princess as a killer. The player spends 20+ hours believing she is saving The Knight. The finale reveals she was always hunting him. |

---

## 📖 Narrative Foundation

### The Truth
The Knight sexually assaulted the Queen. The princess is his daughter — a fact he hid from the world. The Queen died before the game begins. The princess has known her entire life.

### The Setup
The Knight embarks on a quest to slay a dragon. The kingdom celebrates him as a hero. The princess leaves the castle in secret to follow him — not to help, but to reach him before he reaches the dragon.

### The Ending
She catches him before he finds the dragon. She kills him. The dragon was never the point — it was the only thing that could get him moving so she could chase him. The "rescue mission" the player believed in was always an assassination.

### The Protagonist
- Has no name in the world's eyes — referred to only as "the Princess"
- Her name is revealed in the finale as part of the twist
- Cold, flat affect from the opening frame — no fear, no hesitation
- The game never asks the player to feel good about what she does. It just keeps going.

### Narrative Tone Device
Every enemy killed shows a **kill screen** — name, age, a single line of context. The game is counting. By Act IV the player has killed dozens of named humans and felt justified doing it. The finale weaponizes that feeling.

---

## ⚔️ Core Combat System — The Stance System

### Philosophy
There is no attack button. Every action is a stance expression. The princess is not a party of one — she is a force of one. Depth comes from layered systems, not raw numbers.

### The Three Stances

| Stance | Identity | Basic Action |
|---|---|---|
| **Sovereign** | Defense, endurance, pressure, punishment | **Brace** — reduce incoming damage this turn |
| **Ambassador** | Manipulation, debuffs, Morale destruction | **Unsettle** — deal Morale damage, no HP damage |
| **Executioner** | Raw damage, finishers, kill efficiency | **Strike** — direct HP damage |

Removing the attack button forces the player to always be conscious of stance identity. You can never mindlessly act — every action is a declaration.

---

### The Queue System (Aphelios-Inspired)

The princess always has **two stances active simultaneously**:
- **Primary** — dominant stance, defines her basic action
- **Secondary** — modifies the basic action of the Primary

All 3 stances exist in a **fixed rotating queue**:

```
[ Sovereign → Ambassador → Executioner → Sovereign → ... ]
```

**Cycling is automatic every 2 turns.** The player sees a subtle 2-dot indicator counting down. The queue cannot be manually cycled — only the **Authority** ability can override it.

**Example walkthrough:**
```
Start:    Primary = Sovereign   | Secondary = Ambassador
Turn 2 → auto-cycle
          Primary = Ambassador  | Secondary = Executioner
Turn 4 → auto-cycle
          Primary = Executioner | Secondary = Sovereign
Turn 6 → auto-cycle
          Primary = Sovereign   | Secondary = Ambassador  ← back to start
```

> Key tension: you cannot freely choose your stance. You plan around what's coming. Authority exists for when the queue betrays you at the worst moment.

---

### Dual-Stance Basic Action Modifiers

The Secondary stance modifies what the Primary's basic action does:

| Primary | Secondary | Modified Basic Action |
|---|---|---|
| Sovereign | Ambassador | Brace — attacker also loses Morale on hit |
| Sovereign | Executioner | Brace — auto-retaliates for small damage if hit |
| Ambassador | Sovereign | Unsettle — also raises her defense this turn |
| Ambassador | Executioner | Unsettle — if Morale drops below threshold, deal bonus HP damage |
| Executioner | Sovereign | Strike — heals her for a portion of damage dealt |
| Executioner | Ambassador | Strike — also deals small Morale damage alongside HP damage |

---

### Dual-Stance Combat Identities

| Primary | Secondary | Identity |
|---|---|---|
| Sovereign | Ambassador | Counter-controller — bait and punish |
| Sovereign | Executioner | Tank with a killing blow |
| Ambassador | Sovereign | Fortress debuffer — slow war of attrition |
| Ambassador | Executioner | Burst assassin — weaken then destroy |
| Executioner | Sovereign | Glass cannon with an escape hatch |
| Executioner | Ambassador | Manipulator — enemy turns become her turns |

---

## 💎 Crest Gauge & Authority

### Crest Gauge
- Fills **only from stance cycling** (auto-cycle events)
- 5 segments displayed as discrete pips in the UI
- Has no passive drain — only spent by Authority

### Authority
The only way to spend Crest. Named to reflect the princess imposing her will on the system.

- Costs 3 Crest
- Opens a submenu with the 3 stances
- Forces the chosen stance into Primary immediately, bypassing the queue
- Queue order resumes from the forced position afterward
- Greyed out and disabled when Crest is below 3

> The Crest Gauge is a tension dial, not a power button. It asks: "How badly do you need that stance right now?"

**Keyboard shortcut:** `A` opens Authority submenu, `1 / 2 / 3` selects stance.

---

## 😨 Morale System

Every enemy has a **Morale bar** separate from HP — a psychological health meter.

### Morale Thresholds

| Morale % | Effect |
|---|---|
| **75%** | Enemy hesitates, loses 1 action next turn |
| **50%** | Enemy telegraphs moves more clearly (free Wit bonus) |
| **25%** | Enemy starts making mistakes — self-debuffs, misses |
| **0%** | Enemy **breaks** — player seizes full control for 1 turn |

### At Zero Morale — Enemy Control
- Player selects one action from the enemy's own moveset
- They execute it on any target — other enemies, themselves, hazards
- After the controlled turn, **the enemy dies** — the psychological break is fatal
- Most powerful against groups — forces enemies to kill each other

> Ambassador stance is the most terrifying stance in the game because of this system. She doesn't just kill — she makes them kill each other.

### Morale Visibility
- **Low Wit:** Morale bar hidden or shown as a vague shadowed bar
- **High Wit:** Full Morale bar visible with percentage

### Morale Color Coding (UI)
- Above 50%: green
- 25–50%: amber
- Below 25%: red
- Broken: purple — "Awaiting command"

---

## 📈 Stat System

Every stat changes how the game is played, not just raw numbers:

| Stat | Effect | Flavor Text |
|---|---|---|
| **Wit** | Reveals enemy intent detail, shows Morale bar | *"She studies before she strikes"* |
| **Poise** | Reduces penalties from unfavorable dual-stance combos | *"She does not flinch"* |
| **Fervor** | Reduces Crest cost of Authority | *"She moves like the world is ending"* |
| **Resolve** | Compounds buffs the longer she stays in the same Primary | *"She does not waver"* |

### Philosophical Stat Split
Fervor rewards flexibility and aggression. Resolve rewards patience and commitment. They are opposing playstyles baked into the stat screen — two players at level 28 can feel completely different.

---

## 🔄 Combat Flow

### Round Structure
```
ROUND START
  → Enemy Intent revealed (detail gated by Wit)

PLAYER TURN
  → Select basic action OR ability (Z / X / C)
  → Select target (Q / W / E)
  → Confirm (Enter)
  → Auto-cycle triggers if cycle counter hits 2

ENEMY TURN
  → Enemies execute their intent
  → Morale shifts resolve
  → Status effects tick

ROUND END
  → Cooldowns tick down
  → Stance locks expire
  → Cycle counter advances
```

### Player Turn Logic
- **Basic action** — always available, no cost, stance-dependent
- **Ability 1 / Ability 2** — equipped from stance tree, has cost or cooldown
- **Authority** — costs 3 Crest, forces a stance choice via submenu
- No manual cycle button — cycling is automatic and structural

### Keyboard Map
| Key | Action |
|---|---|
| `Z` | Select basic action |
| `X` | Select equipped ability 1 |
| `C` | Select equipped ability 2 |
| `Q / W / E` | Target enemy 1 / 2 / 3 |
| `Enter` | Confirm selected action on target |
| `A` | Open Authority submenu |
| `1 / 2 / 3` | Force stance (while Authority open) |
| `Escape` | Close Authority submenu |

---

## 😤 Enemy Design Principles

### Morale State Behavior
- **High Morale:** Hits hard, acts confidently, one big telegraphed strike
- **Damaged Morale:** Erratic, more actions, unpredictable — more dangerous than fresh
- **Broken Morale:** Controlled by player, then dies

> A half-broken enemy is the most dangerous enemy on the field.

### Enemy Action Budget

| Enemy Tier | Action Points |
|---|---|
| **Grunt** | 1 AP — one simple attack |
| **Elite** | 2 AP — attack + buff, or attack twice |
| **Boss** | 3–4 AP — complex sequences, phase-dependent |

### Enemy Intent System
- **Low Wit:** Vague icon — "Enemy is preparing something"
- **High Wit:** Full detail — "Heavy Slash — ~28 dmg"

### Kill Screens
Every enemy death shows: name, a single descriptor line. Brief. Clinical. The game never lets the player forget these are people.

Example: *"Guard Aldric, 34. Served the crown 11 years."*

---

## 🗡️ Ability System

### Ability Slots
- Each stance has **2 active ability slots** equipped at a time
- Chosen before battle or at save points
- Player unlocks up to 6 abilities per stance over the game
- Total of 6 abilities equipped simultaneously (2 per stance)
- Every unlock is a dilemma — you can never bring everything

### Ability Cost Types

| Cost Type | Description |
|---|---|
| **Crest Gauge** | Drains your Authority resource |
| **HP cost** | Executioner's brutal moves cost her own blood |
| **Stance lock** | Locks her into that stance for 1 turn |
| **Cooldown turns** | Strongest abilities usable every 2–3 turns |

### Late Ability Conditions
- *Undying Throne* — only triggers if she took damage in the last 2 turns
- *Long Live the Queen* — requires Morale to have been damaged by Ambassador this battle
- *Regicide* — requires Sentence to have been applied first

---

## 📋 Stance Ability Trees

### 👑 Sovereign Stance — *Endurance, pressure, punishment*

| Level | Ability | Description |
|---|---|---|
| 2 | **Iron Crown** | Reduce all incoming damage by 20% for 2 turns |
| 5 | **Royal Aegis** | Negate the next attack entirely, store its damage as bonus on your next hit. Capped at 150% of base attack value. |
| 9 | **Unyielding** | If HP drops below 25%, gain a free Authority use that costs no Crest |
| 14 | **Sovereign's Decree** | Force all enemies to target her for 1 turn — Morale damage taken is doubled back at them |
| 20 | **Undying Throne** | Once per battle, survive a killing blow with 1 HP and immediately refill Crest Gauge. Requires damage taken in last 2 turns. |
| 28 | **The Crown Bleeds** | Passive — every hit she absorbs fills the Crest Gauge slightly |

---

### 🤝 Ambassador Stance — *Manipulation, Morale destruction, enemy exploitation*

| Level | Ability | Description |
|---|---|---|
| 2 | **Silver Tongue** | Reduce one enemy's Morale by 15% without attacking |
| 5 | **Fracture** | Target an enemy's psychological weak point — doubles Morale damage from all sources for 2 turns |
| 9 | **Puppet's String** | When an enemy is controlled, they perform TWO actions instead of one before dying |
| 14 | **Shatter** | AoE Morale attack — all enemies lose 20% Morale simultaneously |
| 20 | **The Ambassador's Gambit** | Sacrifice 50% of Crest Gauge to instantly break one enemy's Morale to 0 |
| 28 | **Long Live the Queen** | Controlled enemies serve for 2 full turns before collapsing. Requires Ambassador Morale damage dealt this battle. |

---

### ⚰️ Executioner Stance — *Raw damage, finishers, kill efficiency*

| Level | Ability | Description |
|---|---|---|
| 2 | **First Blood** | First attack in a battle always crits |
| 5 | **Clean Cut** | Attacks that kill an enemy instantly restore a small portion of Crest Gauge |
| 9 | **Sentence** | Mark a target — next Executioner attack against them deals 40% bonus damage |
| 14 | **Massacre** | If 2+ enemies are killed in the same turn, deal splash damage to remaining enemies |
| 20 | **Headsman's Ritual** | Charge for one turn — next attack ignores all enemy defense stats entirely |
| 28 | **Regicide** | Once per battle, one attack deals damage equal to 30% of the target's maximum HP. Requires Sentence applied first. |

---

### 🔀 Dual-Stance Combo Abilities

Unlocked only when specific stances are paired:

| Combination | Level | Ability | Description |
|---|---|---|---|
| Sovereign + Ambassador | 12 | **Sovereign's Trap** | Bait an enemy into attacking, then seize Morale control of them mid-strike |
| Ambassador + Executioner | 18 | **Whisper & Cut** | Fracture a target's Morale then execute them in the same turn — skips the usual 2-turn setup |
| Executioner + Sovereign | 24 | **The Last Wall** | Tank a hit for 0 damage and immediately counter with an Executioner finisher |

---

## 🗺️ Game Progression — World Structure

**Level range:** 1–30 | **Acts:** 4 | **Progression:** Kill-based XP

---

### Opening — The Escape (Tutorial)

The game opens in darkness. Stone scraping stone. A hand-drawn cutscene — static illustrated panels:
- Panel 1: A hidden passage behind the throne room wall
- Panel 2: Her face for the first time. Young. Completely flat. No fear.
- Panel 3: A portrait of the Queen on the wall. She doesn't look at it.
- Panel 4: The castle gates. Soldiers. The world outside dark and vast.

The tutorial is the escape through the castle — servant corridors, guard barracks, outer courtyard. The first enemy she kills is not a monster. It is a man.

**Tutorial encounter sequence:**

| Encounter | Mechanic Taught |
|---|---|
| 1 sleeping guard | Basic Executioner Strike — first kill, forced |
| 2 patrolling guards | Stance queue introduced |
| Barracks room | Morale system — control a broken guard to kill his partner |
| The courtyard | Crest Gauge and Authority introduced |

**Tutorial Boss — Sergeant Maren:** Forces Ambassador to crack her Morale before Executioner can finish her.
Kill screen: *"Sergeant Maren, 41. Never lost a fight. Never ran from one."*

---

### ACT I — The Kingdom's Edge *(Levels 1–7)*
> She leaves the castle. The world outside is ugly and she begins killing to survive.

- **Teaches:** Basic stance cycling, Crest Gauge, Morale basics
- **Enemies:** Human soldiers, deserters, bandits — low Morale, easy to break
- **Zones:** The King's Road → The Burned Village → The Checkpoint Fort
- **Narrative thread:** Following the Knight's trail. Kill screens count every body.
- **Boss: The Captain of the Gate** — left behind by the Knight to slow her down. He knows who she is. Two-phase fight. Kill screen: *"The Captain, name unknown. Loyal to the end. To the wrong man."*

---

### ACT II — The Wilds *(Levels 8–15)*
> Deep forests and ruins. Monsters replace humans. The killing becomes easier — that's the point.

- **Teaches:** Dual-stance combos, enemy diversity, Wit investment paying off
- **Enemies:** Beasts, cursed creatures, dark magic users with unpredictable intent
- **Boss: The Witch of the Wilds** — high Morale regeneration, punishes Ambassador spam, forces Executioner

---

### ACT III — The Occupied City *(Levels 16–23)*
> A city under the dragon's influence. Humans who serve the dragon willingly. Morally complex kills.

- **Teaches:** Multi-enemy Morale chains, controlled enemies fighting each other, late-game stat synergies
- **Enemies:** Cultists, corrupted knights, dragon-blooded soldiers with high Morale resistance
- **Boss: The High Priest** — Phase 1 Morale-immune. Phase 2 collapses entirely.

---

### ACT IV — The Dragon's Ascent *(Levels 24–30)*
> The final stretch. The game makes clear she has left a trail of bodies to get here.

- **Teaches:** Everything — final enemies counter individual stances, forcing fluid cycling
- **Enemies:** Dragon spawn, elite soldiers, corrupted versions of all prior enemy types
- **Boss 1: The Knight** *(the twist)* — mirror fight, same stance system, calls her by her name for the first time
- **Final Boss: The Dragon** — multi-phase, each phase targets a different stance. No single strategy survives. Optional. She doesn't have to fight it.

---

### Kill & XP Economy

| Phase | XP Pacing |
|---|---|
| Act I (1–7) | Generous — fast early levels to hook the player |
| Act II–III (8–23) | Slows — requires boss kills and harder enemy types |
| Act IV (24–30) | Brutal — partially locked behind Act IV content |

> Every kill feels like a transaction. She spends lives to become something.

---

## 🖥️ UI Design

### Design Language
- **Color palette:** Deep blacks, dark browns, gold for royalty, red for damage, purple for broken Morale. Never bright or cheerful.
- **Typography:** MotionControl font (already in project assets)
- **Transitions:** Slow fades or horizontal wipes
- **Art split:** Pixel art for sprites and environments, hand-drawn for portraits and key art

---

### ⚔️ Combat Panel

**Layout:** Bottom-heavy. Top ~65% is pure battlefield. All UI lives in a panel anchored to the bottom.

**Panel structure — two rows:**

```
ROW TOP:  [ Princess Block ] | [ Stance Block ] | [ Actions Block ]
ROW BOTTOM: [ Enemies Block (up to 3 cards) ] | [ Equipped Abilities (6 slots) ]
TOOLTIP BAR: single line, always visible at bottom
```

#### Princess Block
- HP bar (red fill)
- Crest Gauge (5 discrete amber segments, fills on auto-cycle)

#### Stance Block
- 3 stance pills in a row: Primary (bright gold border) → Secondary (dimmed) → Queued (nearly invisible)
- Authority button (star icon, amber border, disabled below 3 Crest)
- Authority submenu: pops above button, 3 choices with keyboard hints (1/2/3)
- Cycle timer: 2 subtle dots, one lights per turn, cycles on turn 2

#### Actions Block
- 3 buttons: Basic Action (Z), Ability 1 (X), Ability 2 (C)
- Basic action label changes based on current Primary stance (Brace / Unsettle / Strike)
- Disabled buttons shown at 30% opacity with cooldown text

#### Enemy Cards (up to 3)
Each card shows:
- Enemy name + tier badge (Grunt / Elite / Boss)
- Morale bar (color-coded by percentage)
- Intent row (icon + text, Wit-gated detail)
- Targeted state: red border
- Broken state: purple border + "Awaiting command"

Keyboard targets: Q (enemy 1), W (enemy 2), E (enemy 3)

#### Equipped Abilities Sidebar
- 6 slots total (2 per stance, all visible)
- Cooldown shown inline
- Greyed at 30% opacity when unavailable

#### Tooltip Bar
- Single persistent line at the very bottom
- Updates on every selection, targeting, and confirmation step
- The only place instructions appear — no popups, no nested menus

---

### 🗺️ Out of Combat UI
- Minimal HUD — small HP indicator top left only
- Area title card fades in on zone entry
- No mini-map (game is linear)

---

### 📋 Menus

#### Pause Menu
Dark semi-transparent overlay, vertical list: RESUME / ABILITIES / STATS / SAVE / SETTINGS / QUIT

#### Abilities Screen
- Three columns, one per stance with color identity
- Locked abilities shown as greyed silhouettes with level requirement
- 2 active equip slots at top of each column
- Tooltip panel on right

#### Stats Screen
- Princess portrait left (hand-drawn), stats right with flavor text
- On level up: manual allocation screen

---

### 🎬 Special Screens

#### Title Screen
Full hand-drawn illustration — princess from behind, facing distant dark castle. Minimal text.

#### Game Over
Single narrative line (changes by location/killer): *"She never reached him."* Portrait fades to black. TRY AGAIN / MAIN MENU.

#### Save / Checkpoint
Auto-written one-sentence journal entry from the princess's perspective. Purely flavor.

#### Boss Kill Screen
Still frame — princess standing over the fallen. Hand-drawn portrait style. Enemy epitaph fades in. No score.

---

## 🏗️ Technical Implementation (Godot 4.6)

### Project Structure
```
res://
├── Assets/          ← sprites, fonts, audio
├── Characters/      ← character-specific scenes
├── Dialogue/        ← JSON dialogue files
├── Resources/       ← .gd resource scripts + .tres data files
│   └── Enemies/     ← enemy .tres files (e.g. Knight1.tres)
├── Scenes/          ← .tscn scene files
└── Scripts/         ← .gd scripts
```

### Resource Scripts (completed)
| File | Type | Purpose |
|---|---|---|
| `EnemyData.gd` | Resource | Enemy identity, HP, tier, kill epitaph |
| `morale_profile.gd` | Resource | Morale values and threshold behaviors |
| `intent_entry.gd` | Resource | Single action + weight + morale threshold |
| `intent_set.gd` | Resource | Weighted action pool with morale-modified roll |
| `enemy_action.gd` | Resource | Action stats, icons, damage preview text |
| `loot_table.gd` | Resource | XP value and drop configuration |

### Scene Scripts (in progress)
| File | Attached To | Status |
|---|---|---|
| `enemy_controller.gd` | `enemy.tscn` | ✅ Complete — clean, no errors |
| `stance_pill.gd` | `stance_pill.tscn` | ✅ Complete |
| `combat_panel.gd` | `combat_panel.tscn` | 🔄 In progress |
| `stance_queue.gd` | StanceQueue node | 🔄 In progress |
| `action_button.gd` | Action button scenes | 🔄 In progress |
| `enemy_card.gd` | `enemy_card.tscn` | ⏳ Not started |
| `combat_manager.gd` | `combat_manager.tscn` | ⏳ Stubbed |

### Combat Panel Scene Tree
```
CombatPanel (CanvasLayer) — combat_panel.gd
└── PanelContainer
    └── VBoxContainer
        ├── RowTop (HBoxContainer)
        │   ├── PrincessBlock (VBoxContainer)
        │   │   ├── HPBar (TextureProgressBar)
        │   │   └── CrestSegments (HBoxContainer)
        │   ├── StanceBlock (VBoxContainer)
        │   │   ├── StanceQueue (HBoxContainer) — stance_queue.gd
        │   │   │   ├── PillPrimary (StancePill scene)
        │   │   │   ├── PillSecondary (StancePill scene)
        │   │   │   └── PillQueued (StancePill scene)
        │   │   ├── AuthorityBtn (Button)
        │   │   └── CycleTimer (HBoxContainer)
        │   └── ActionsBlock (VBoxContainer)
        │       ├── ActionBasic (Button) — action_button.gd
        │       ├── ActionAbility1 (Button) — action_button.gd
        │       └── ActionAbility2 (Button) — action_button.gd
        └── RowBottom (HBoxContainer)
            ├── EnemiesBlock (HBoxContainer) ← enemy cards spawn here
            ├── AbilitiesBlock (VBoxContainer) ← 6 ability slots
            └── TooltipBar (Label)
```

### Stance Pill Scene Tree
```
StancePill (PanelContainer) — stance_pill.gd
└── VBox (VBoxContainer)
    ├── Icon (TextureRect)
    └── NameLabel (Label)
```

**Roles:** `primary` (gold border, full opacity), `secondary` (dimmed border, 0.75 opacity), `queued` (near invisible, 0.4 opacity). Style applied via `StyleBoxFlat` override at runtime.

### Actual Project File Structure
```
res://
├── Assets/
│   ├── princess_sprite-Sheet.png
│   ├── princess.png
│   ├── Guard_knight.png
│   ├── panelbg.png
│   ├── frame.png
│   └── motion-control/
│       ├── MotionControl-Bold.otf      ← primary game font
│       └── MotionControl-BoldItalic.otf
├── Characters/                         ← empty, reserved
├── Dialogue/
│   └── intro.json
├── Resources/
│   ├── EnemyData.gd
│   ├── morale_profile.gd
│   ├── intent_entry.gd
│   ├── intent_set.gd
│   ├── enemy_action.gd
│   ├── loot_table.gd
│   └── Enemies/
│       └── Knight1.tres
├── Scenes/
│   ├── combat_manager.tscn
│   ├── combat_panel.tscn
│   ├── enemy.tscn
│   ├── intro.tscn
│   ├── main.tscn
│   ├── princess.tscn
│   ├── tutorial_1.tscn
│   ├── DialogueController.tscn
│   └── DialoguePanel.tscn
└── Scripts/
    ├── enemy_controller.gd             ✅ complete
    ├── stance_pill.gd                  ✅ complete
    ├── combat_panel.gd                 🔄 in progress
    ├── stance_queue.gd                 🔄 in progress
    ├── action_button.gd                🔄 in progress
    ├── combat_manager.gd               ⏳ stubbed
    ├── intro.gd
    ├── main.gd
    ├── princess.gd
    ├── tutorial_1.gd
    └── DialogueController.gd
```

### Signal Architecture
```
EnemyController → morale_changed(current, maximum)  → EnemyCard.update_morale()
EnemyController → intent_selected(action)           → EnemyCard.update_intent()
EnemyController → died                              → CombatManager._on_enemy_died()
EnemyCard       → card_clicked(index)               → CombatPanel.target_enemy()
CombatPanel     → action_confirmed(action, target)  → CombatManager._on_action_confirmed()
CombatPanel     → authority_used(stance)            → CombatManager._on_authority_used()
```

### Turn Loop (CombatManager)
```
start_battle(enemy_list)
  → spawn enemy nodes + UI cards
  → wire all signals
  → _begin_player_turn()

_begin_player_turn()
  → roll enemy intents
  → set phase = PLAYER

_on_action_confirmed(action, target)
  → _execute_player_action()
  → await 0.6s
  → _run_enemy_turns()
  → await 0.4s
  → _begin_player_turn()
```

---

## 🎬 Opening — The Escape (Pre-Act I Tutorial)

### Cutscene — Hand-Drawn Static Panels
Five illustrated panels, no animation, storybook style:

1. A hidden passage behind the throne room wall. A figure squeezing through.
2. Her face — young, expression completely flat. No fear. No hesitation.
3. A portrait on the throne room wall — the Queen, beautiful, sad-eyed. The princess doesn't look at it.
4. The castle gates below. Soldiers. The world outside dark and vast.
5. Title card fades in. No subtitle. No tagline.

### Tutorial Zone — Inside the Castle
She is still inside castle walls. Every encounter is a guard or soldier doing their job. The first kill is unavoidable — forced by the narrative.

| Encounter | Mechanic Taught |
|---|---|
| 1 lone guard, sleeping | Basic Executioner Strike — first kill, forced |
| 2 guards patrolling | Stance queue introduced — cycle to Ambassador to Unsettle one, Strike the other |
| The Barracks Room | Morale system — break one guard, control them to kill their partner |
| The Courtyard | Authority introduced — queue is wrong, must force a stance to reach the exit |

**Kill screens begin here.** Every human killed shows their name, age, years of service. The game is counting from the first minute.

### Tutorial Boss — Sergeant Maren
First real fight. High Sovereign energy — endures, hits hard, protects soldiers behind her. Forces Ambassador to crack her Morale before Executioner can finish her.

Kill screen: *"Sergeant Maren, 41. Never lost a fight. Never ran from one."*

---

## 🌲 Act I — The Kingdom's Edge (Levels 1–7)

### Setting
Borderlands between kingdom control and lawless wilds. Muddy roads, burned farmhouses, military checkpoints turned bandit camps. Soldiers who stopped getting paid. The kingdom is rotting at its edges — and the game makes sure the player sees it. This world is not worth saving.

### Narrative Thread
She follows The Knight's trail. He passed through days ago. She asks questions with her sword. A recurring mechanic: **witnesses** — one surviving enemy per fight, too broken to fight, whispers something about The Knight's direction before dying anyway.

### Zone 1 — The King's Road
Abandoned military road. Former royal soldiers collecting tolls by force.
- Enemies: Deserter soldiers, road bandits — low Morale, fold fast
- Dominant stance: Executioner
- Beat: She finds a wanted poster — The Knight's face. *"Hero of the Realm."* She tears it down. Keeps walking.

### Zone 2 — The Burned Village
A village that resisted a deserter warlord. Ash and survivors hiding in a cellar.
- Enemies: Warlord's enforcers — medium Morale, require stance mixing
- Dominant stance: Ambassador (groups, turn them on each other)
- Beat: A survivor child says The Knight rode through, was kind, charmed everyone. The princess says nothing. She leaves them alive — the only people in Act I she doesn't kill.

### Zone 3 — The Checkpoint Fort
Fortified checkpoint now controlled by a self-declared warlord. First Elite enemies.
- Enemies: Fort soldiers (Grunt), Elite captains (2 AP), personal guard
- Dominant stance: Sovereign (outnumbered, war of attrition)
- Beat: In the warlord's quarters — a letter from The Knight. Friendly. Familiar. He knew this man. She burns it.

### Act I Boss — The Captain of the Gate
The Knight's personal enforcer, left behind specifically to slow her down. He knows who she is. He addresses her as *"Princess"* — said like an insult.

**Phase 1:** Pure Sovereign — taunts, endures, baits Crest waste. Morale is iron. Ambassador barely dents it. Player must chip HP with Executioner while weathering retaliations.

**Phase 2 (40% HP):** Drops the shield. Pure aggression, 2 AP. Player must flip — Sovereign Primary to endure, Ambassador Secondary to start cracking Morale during his own attacks.

**Phase 3 (15% HP):** Morale breaks but he doesn't surrender. One final act of will — charges, hits hard. Then he's done.

Kill screen: *"The Captain, name unknown. Loyal to the end. To the wrong man."*

Post-fight: a map on his body. The Knight's route. Act II opens.

1. **She is a force of one** — depth through layered systems, not party size
2. **Every kill is a transaction** — she spends lives to become something
3. **Planning over reaction** — the stance queue rewards foresight
4. **Tension over power fantasy** — Crest and Authority are lifelines, not win buttons
5. **No attack button** — every action is a stance declaration
6. **The narrative twist earns its ending** — the game's violence is intentional and plot-critical
