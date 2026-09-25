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

**Cycling is automatic every turn.** The queue cannot be manually cycled — only the **Authority** ability can override it.

**Example walkthrough:**
```
Turn 1:  Primary = Sovereign   | Secondary = Ambassador
Turn 2 → auto-cycle
         Primary = Ambassador  | Secondary = Executioner
Turn 3 → auto-cycle
         Primary = Executioner | Secondary = Sovereign
Turn 4 → auto-cycle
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
- Fills **only from stance cycling** (auto-cycle events, +1 per cycle)
- 5 segments displayed as discrete pips in the UI
- **Only ever spent by Authority** — abilities are always free
- Has no passive drain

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
| `X` | Select ability slot 1 |
| `C` | Select ability slot 2 |
| `V` | Select ability slot 3 |
| `B` | Select ability slot 4 |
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
- **4 ability slots** equipped simultaneously across all stances (not per-stance)
- Slots are filled from the global ability pool before battle or at save points
- Pool currently has 6 unlocked abilities (2 per stance) — more gated by act progression
- All 4 slots visible as buttons (X / C / V / B) at all times; off-stance abilities are dimmed or locked
- Every build decision is a dilemma — you can never bring everything

### Ability Cost Types

Abilities are always free to use. Crest exists solely to fuel Authority. The only gates on ability use are:

| Cost Type | Description |
|---|---|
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
- **Typography:** Digitalt font (`Assets/Fonts/digitalt-font/Digitalt-04no.ttf`) for UI; hand-drawn/display fonts for key art TBD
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
- 5 buttons: Basic Action (Z), Ability 1 (X), Ability 2 (C), Ability 3 (V), Ability 4 (B)
- Basic action label changes based on current Primary stance (Brace / Unsettle / Strike)
- Disabled buttons shown at 35% opacity with cooldown text
- Off-stance abilities dimmed at 70% (adjacent) or locked at 35% (opposite)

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

## 🔁 Build Priority: Vertical Slice First

The problem is not lack of content — it is the absence of a **concrete, repeatable, playable loop**. Combat is defined. Narrative is defined. Systems are defined. What does not exist yet is a 30–45 minute slice that can be built, tested, and iterated on immediately.

Until that exists, scope questions about Acts II–IV are premature.

---

### The Core Loop (The Entire Game, Reduced)

```
Enter area → Narrative beat → Combat → Kill screen → Reflection → Next area
```

Every step in concrete terms:

| Step | What it is | What it is NOT |
|---|---|---|
| **Enter area** | Static screen, background image, 1–3 selectable nodes | Side-scrolling, open world, spatial movement |
| **Narrative beat** | 1–3 dialogue lines, no branching, no player choice | Cutscene, voiced dialogue, decision tree |
| **Combat** | Already built | — |
| **Kill screen** | Already built | — |
| **Reflection** | Short pause, one journal line, optional stat/ability gain | Menu, inventory, level-up screen |
| **Next area** | Repeat | — |

The Reflection step is what separates fights into meaningful units. Without it, combat and kill screen blur together.

---

### Structure: Node-Based, Not Side-Scrolling

The game's systems — authored narrative, heavy combat, UI-first design — align strongly with **node-based progression**, not spatial exploration. Forcing side-scrolling or open navigation will fight every system already built.

**What you are actually building:**
> A structured sequence of encounters with narrative weight.

Node map example:

```
[Start]
   ↓
[Fight: 1 enemy] — [Fight: 2 enemies]
	   ↓                   ↓
 [Narrative only]    [Elite fight]
	   ↓                   ↓
			[Boss]
			  ↓
		  [End screen]
```

Each node is one of:
- A fight
- A narrative beat
- Both

No walking. No physics. No level design required.

---

### The Vertical Slice (Build This Now)

**Target:** 30–45 minutes of gameplay. 5 nodes. Intro to end screen.

| Node | Type | Purpose |
|---|---|---|
| Intro | Narrative | 3–5 dialogue lines. Establish tone. Transition to first node. |
| Node 1 | Combat — 1 enemy | Basic flow. Stance + basic action only. |
| Node 2 | Combat — 2 enemies | Introduce Morale break clearly. Scripted, slowed. |
| Node 3 | Narrative only | No combat. Player breathes. |
| Node 4 | Combat — 2 enemies (harder) | Dual-stance modifier matters here. |
| Boss | Combat — 1 boss, 2+ mechanics | Morale pressure + stance cycling both required. |
| End screen | Narrative | One line. Return to menu. |

**Do not expand scope until this is playable.**

---

### Minimal Systems Required

You do NOT need to build for this slice:

- Full world map
- All abilities
- All stats
- All Acts (II–IV)

You ONLY need:

| System | Status |
|---|---|
| Node selection screen (simple, even text-based) | ❌ Not built |
| Node → Combat hook (start/finish) | ✅ Exists in zone_1.gd |
| Narrative display between nodes | ✅ DialogueController exists |
| Post-combat reflection / Memoir screen | ✅ memoir.tscn exists |
| State machine tying all steps together | ❌ Not built |

---

### GameFlowManager — Implementation Approach

Create one scene: `GameFlowManager.tscn`

It owns the entire loop as a simple state machine:

```
STATE: NODE_SELECT   → show node map, player picks next encounter
STATE: NARRATIVE     → play dialogue lines, await completion
STATE: COMBAT        → hand off to CombatManager, await battle_won / battle_lost
STATE: POST_COMBAT   → kill screen → memoir → brief idle beat
STATE: END           → end screen, return to menu
```

Each node is pure data:

```gdscript
# NodeData (Dictionary or Resource)
{
	"type":     "combat" | "narrative" | "both",
	"enemies":  [],        # PackedScene paths, combat nodes only
	"dialogue": [],        # String lines, narrative nodes only
	"epitaph":  "",        # shown on kill screen
}
```

No overengineering. The node map is just an array of these dicts walked in sequence for the vertical slice — the visual selection layer comes later.

---

### Why This Changes Everything

Right now the design is answering: *"What is the full experience of the game?"*

That question cannot be answered until you can answer: *"What does 5 minutes feel like?"*

The vertical slice gives:
- **Flow clarity** — is the loop rhythm right?
- **UX validation** — does combat pacing work end-to-end?
- **Pacing feedback** — are narrative beats landing?
- **Real, shippable progress**

Once the slice is playable, every other design question becomes answerable through play rather than speculation.

---

## 🎯 Combat UX Roadmap

The project is structurally strong. The issue is not lack of systems — it is **cognitive load and pacing of information**. The design is currently dense, deterministic, and constantly demanding attention. That creates friction in flow rather than tension.

---

### 1. Reduce Decision Friction Per Turn

Each turn currently asks the player to process simultaneously:

| What | Load |
|---|---|
| Primary stance + Secondary modifier | High |
| Queue prediction (what's coming next) | High |
| Crest availability | Medium |
| Enemy intent (Wit-gated) | Medium |
| Morale thresholds | Medium |
| Ability availability + cooldowns | High |
| Target selection | Medium |

This is excessive for a single decision window. Fix: introduce **decision layering**.

**Default path (fast play):**
- Z → basic action auto-targets last selected enemy
- No re-evaluation required — player stays in flow

**Deliberate path (slow play):**
- Player manually engages abilities, targeting, Authority

This gives the player two speeds: *low cognition* (execution state) and *high cognition* (strategic intervention). Without this, every turn feels equally heavy.

---

### 2. Visual Hierarchy (Critical)

The UI contains all necessary information, but nothing clearly communicates *"this is what matters right now."*

**Current problems:**
- Stance system is central but visually equal to everything else
- Enemy intent competes with Morale visually
- Crest is important but passive in presentation

**Fixes:**

**A. Stance Dominance**
- Primary stance should dominate the entire UI frame — not just a pill
- Subtle screen tint or ambient color shift based on current Primary
- Secondary stance appears only as a modifier tag, not a co-equal display

**B. Threat Focus**
- The most dangerous enemy this turn should be auto-highlighted
- Priority based on: incoming damage > Morale threshold proximity
- Removes scanning effort; player's eye lands on the right card

**C. Crest Urgency**
- At 3+ Crest: Authority button pulses subtly
- At 5 Crest: strong visual pressure — player is wasting potential
- Crest should feel like a resource under pressure, not a passive counter

---

### 3. Onboarding: Gate Understanding, Not Mechanics

The player currently perceives all systems at once even if encounters are structured to introduce them gradually.

**Systems introduced in a short window:**
- Stance system
- Queue system
- Morale system
- Authority
- Dual-stance modifiers

**Fixes:**

| Window | What the player sees |
|---|---|
| Fights 1–2 | Secondary stance effect text hidden. Only Primary effect shown. |
| Fight 3 | "Secondary modifies Primary" introduced with a forced combination example. |
| First Morale break | Scripted and slowed. 0.5s pause before control phase. The player must feel the gravity of it. |
| First Authority use | Forced in a losing situation. Player must feel: *"I needed this."* |

The goal is that when a system fully unlocks in the player's understanding, they have already used it — they just didn't know the full depth yet.

---

### 4. Flow Break: Insert Decompression Cycles

The game is heavy, violent, mechanically demanding, and emotionally oppressive. Without decompression cycles, the result is **fatigue, not tension**.

**Fixes:**
- After every fight: 2–3 seconds of no input, no UI pressure — just idle character animation + ambient audio
- Memoir screen: slow transitions, no immediate input required, player sets the pace
- Exploration: slightly slower movement than expected; forces pacing down between encounters

---

### 5. Input Ergonomics

Current mapping is logically correct but not ergonomic. The player's attention is spread across the keyboard.

**Current:**
- Actions: Z / X / C / V / B
- Targets: Q / W / E
- Authority: A + 1 / 2 / 3

**Target layout:**
- Left hand = all actions (Z / X / C)
- Right hand = confirmation / targeting
- Target cycling: **Tab** cycles enemies instead of Q / W / E
- Authority: Hold A + directional key instead of a submenu

This reduces hand movement and creates a rhythmic input loop.

> Implementation note: reducing to 3 ability buttons (X / C / V) from 4 aligns with the left-hand cluster and removes the reach to B.

---

### 6. Feedback Timing

Systems resolve correctly but flow depends on *timing feel*. Fixed waits (0.6s, 0.4s) create monotony. Timing should be adaptive.

| Event type | Target resolution time |
|---|---|
| Basic action | ~0.25s |
| Ability | ~0.35s |
| Enemy attack | ~0.3s per attacker |
| Morale threshold crossed | ~0.5s + tooltip beat |
| Morale break sequence | 0.6–0.8s entry pause |
| Kill screen trigger | Brief hit-stop freeze (~0.1s) before transition |
| Authority force | Slightly slower — it should feel decisive |

Big events slow down; routine actions resolve fast. This creates **rhythm** instead of monotony.

---

### 7. Core Flow Loop (Design Target)

The current design is built around: *"the player must always think."*

Good flow requires: *"the player alternates between thinking and executing."*

There is currently no execution phase — only constant evaluation.

**Target loop:**

```
1. READ   → enemy intent, current stance (fast — 1–2 seconds)
2. DECIDE → light (Z + Enter) or heavy (ability, Authority, target swap)
3. EXECUTE → input resolves quickly and clearly
4. OBSERVE → result is unambiguous (numbers, color, feedback)
5. RESET  → brief idle beat before next turn
```

If step 1 or 2 is overloaded, flow breaks. All UX work in this roadmap reduces load on those two steps.

---

### Priority Order for Implementation

| Priority | Change | Effort |
|---|---|---|
| 1 | Auto-target last enemy on Z (fast path) | Low |
| 2 | Crest pulse at 3+ / pressure flash at 5 | Low |
| 3 | Auto-highlight most dangerous enemy card | Medium |
| 4 | Adaptive action resolution timing | Medium |
| 5 | Tab target cycling (replace Q/W/E) | Medium |
| 6 | Scripted first Morale break + Authority force | Medium |
| 7 | Hide Secondary effect text in early fights | Low |
| 8 | Post-fight decompression beat (idle + audio) | Low |
| 9 | Primary stance ambient tint/aura on UI | High |

---

## 🏗️ Technical Implementation (Godot 4.6)

### Project Structure
```
res://
├── Assets/          ← sprites, fonts, audio
├── Characters/      ← character-specific scenes
├── Dialogue/        ← JSON dialogue files
├── Resources/       ← .gd resource scripts + .tres data files
│   └── Enemies/     ← enemy .tres files + per-enemy resources
├── Scenes/          ← .tscn scene files
└── Scripts/         ← .gd scripts
```

---

### Resource Scripts
All resource scripts live in `Resources/` alongside their `.tres` files.

| File | Class | Purpose |
|---|---|---|
| `EnemyDefinition.gd` | `EnemyDefinition` | All enemy data in one resource: name, hp, morale, regen, actions, passives, dialogue, kill_epitaph |
| `enemy_action.gd` | `EnemyAction` | Action stats: action_name, damage_value, morale_damage, icons, preview text, base_weight, morale_threshold |
| `EnemyPassive.gd` | `EnemyPassive` | Passive effect: trigger_stance, effect type, value, description |
| `loot_table.gd` | `LootTable` | XP value and drop configuration (future) |

**Per-enemy files in `Resources/Enemies/` and `Scenes/Enemies/`:**

Each enemy is two files — a scene and a definition:

| Scene | Definition | Enemy |
|---|---|---|
| `Scenes/Enemies/GateWarden.tscn` | `Resources/Enemies/def_gate_warden.tres` | Gate Warden — 25 HP, 30 Morale, grunt |
| `Scenes/Enemies/BarracksCohort.tscn` | `Resources/Enemies/def_barracks_cohort.tres` | Barracks Cohort — 38 HP, 45 Morale, grunt |
| `Scenes/Enemies/RoyalEnforcer.tscn` | `Resources/Enemies/def_royal_enforcer.tres` | Royal Enforcer — 55 HP, 70 Morale, elite |
| `Scenes/Enemies/GateCaptain.tscn` | `Resources/Enemies/def_gate_captain.tres` | Gate Captain — 85 HP, 90 Morale, boss |

Each scene is a Node2D with `EnemyController` script and `@export var definition: EnemyDefinition` wired to its `.tres`. The `EnemyDefinition` embeds all actions and passives as sub-resources — no separate files needed.

To add a new enemy: create a `.tscn` in `Scenes/Enemies/`, create a `def_*.tres` in `Resources/Enemies/`, add the `.tscn` path to a FIGHTS entry in `zone_1.gd`.

---

### Script Status
| File | Class | Scene | Status |
|---|---|---|---|
| `Scripts/combat_manager.gd` | `CombatManager` | `combat_manager.tscn` | ✅ Complete — DIALOGUE phase added |
| `Scripts/combat_panel.gd` | `CombatPanel` | `combat_panel.tscn` | ✅ Complete |
| `Scripts/stance_panel.gd` | `StancePanel` | `stance_panel.tscn` | ✅ Complete — stance display + blocking dialogue system |
| `Scripts/action_panel.gd` | `ActionPanel` | `action_panel.tscn` | ✅ Complete — 5-button action panel with focus cursor |
| `Scripts/enemy_controller.gd` | `EnemyController` | `Scenes/Enemies/*.tscn` | ✅ Complete |
| `Scripts/enemy_card.gd` | `EnemyCard` | `enemy_card.tscn` | ✅ Complete |
| `Scripts/stance_queue.gd` | `StanceQueue` | (node in stance_panel.tscn) | ✅ Complete |
| `Scripts/stance_pill.gd` | `StancePill` | `stance_pill.tscn` | ✅ Complete — glass style removed |
| `Scripts/action_button.gd` | `ActionButton` | (inline in combat_panel.tscn) | ✅ Complete |
| `Scripts/player_state.gd` | `PlayerState` | (child node, no scene) | ✅ Complete |
| `Scripts/ability_system.gd` | `AbilitySystem` | (child node, no scene) | ✅ Complete |
| `Scripts/enemy_turn_system.gd` | `EnemyTurnSystem` | (child node, no scene) | ✅ Complete |
| `Scripts/morale_break_system.gd` | `MoraleBreakSystem` | (child node, no scene) | ✅ Complete |
| `Scripts/DialogueController.gd` | — | `DialogueController.tscn` | ✅ Used for intro JSON dialogue sequence only |
| `Scripts/game_state.gd` | `GameState` | (autoload singleton) | ⚠️ No disk persistence — stats reset on quit |
| `Scripts/zone_1.gd` | — | `zone_1.tscn` | ✅ Complete — 5 fights, full narrative→combat→kill screen→memoir flow |
| `Scripts/memoir.gd` | `Memoir` | `memoir.tscn` | ✅ Complete |
| `Scripts/title_screen.gd` | — | `title_screen.tscn` | ✅ Complete |
| `Scripts/intro.gd` | — | `intro.tscn` | ✅ Complete |
| `Scripts/game_over_screen.gd` | `GameOverScreen` | `game_over_screen.tscn` | ✅ Complete |
| `Scripts/victory_screen.gd` | `VictoryScreen` | `victory_screen.tscn` | ✅ Complete |

---

### System Summaries

#### `EnemyController` — Enemy runtime state
Attached to `enemy.tscn`. One instance per enemy in battle. Owns all runtime state for a single enemy: current HP, current morale, current intent, and morale state flags.

**What it handles:**
- HP damage via `take_damage(amount)` — emits `hp_changed`, calls `die()` at 0
- Morale damage via `take_morale_damage(amount)` — applies `morale_damage_multiplier` (set by Fracture ability), checks thresholds
- Threshold detection at 75 / 50 / 25 / 0% morale — each fires exactly once per battle
- Intent selection via `select_intent()` — delegates to `IntentSet.roll()`
- Break moveset via `get_break_actions()` — returns unique `EnemyAction` list from intent pool
- Death via `die()` — emits `died`, calls `queue_free()`

**State flags:** `is_hesitating`, `intent_exposed`, `is_erratic`, `is_broken`, `morale_damage_multiplier`

**Signals emitted:** `hp_changed`, `morale_changed`, `intent_selected`, `threshold_crossed(int)`, `morale_broken`, `died`

---

#### `PlayerState` — Player HP and buff state
Child node created by `CombatManager._init_systems()`. Single source of truth for the player's combat state. No scene attachment — pure logic node.

**What it handles:**
- HP tracking with `take_damage()` and `heal()`
- All turn-buff booleans: `bracing`, `brace_morale_punish`, `brace_retaliates`, `ambassador_defense`
- Duration-based state: `iron_crown_turns`, `royal_aegis_active`, `royal_aegis_stored`
- Damage reduction pipeline in `apply_incoming(raw, attacker)`:
  1. Royal Aegis check — if active, stores damage and returns 0
  2. Applies brace, ambassador defense, and iron crown reductions in sequence
  3. Fires side effects: morale punish on attacker, retaliation damage
- `clear_turn_buffs()` — called after every enemy-turn sequence
- `clear_all_buffs()` — called on battle reset

**Signals emitted:** `hp_changed(current, maximum)`, `player_died`, `aegis_fired(stored)`

---

#### `AbilitySystem` — All player ability execution
Child node created by `CombatManager._init_systems()`. Contains every ability's effect logic. Dependencies injected: `player_state`, `combat_panel`.

**What it handles:**

Basic actions (dispatched from `execute_basic(primary, secondary, target)`):
- **Brace** (Sovereign primary): Sets `player_state.bracing = true`. Secondary modifies: Ambassador adds morale punish on hit; Executioner adds retaliation.
- **Unsettle** (Ambassador primary): Deals `UNSETTLE_MORALE_DMG` (15) morale damage. Secondary modifies: Sovereign raises ambassador_defense; Executioner deals bonus HP damage if a threshold is crossed.
- **Strike** (Executioner primary): Deals `STRIKE_BASE_DMG` (20) + any stored Royal Aegis bonus + First Blood crit (1.5×). Secondary modifies: Sovereign heals 40% of damage dealt; Ambassador also deals morale damage.

Active abilities (dispatched from `execute_ability(id, target)`):
| Ability ID | Name | Stance | Cooldown | Effect |
|---|---|---|---|---|
| `edict_of_delay` | Edict of Delay | Sovereign | 2 turns | Suppresses next auto-cycle — primary stance holds for 1 extra turn |
| `royal_aegis` | Royal Aegis | Sovereign | 2 turns | Negates the next hit entirely; stores damage as Strike bonus (capped at 150%) |
| `gaslight` | Gaslight | Ambassador | 2 turns | Swaps secondary and queued stances immediately |
| `silver_tongue` | Silver Tongue | Ambassador | 2 turns | Deals 15% of enemy's max morale as morale damage |
| `the_shortcut` | The Shortcut | Executioner | 2 turns | Instantly cycles the queue; grants a free basic action on the new primary |
| `clean_cut` | Clean Cut | Executioner | 3 turns | Next kill grants 1 Crest |

**Mismatch rules** (off-stance ability use):
- Adjacent stance: ability usable at 50% reduced effectiveness
- Opposite stance (`sovereign` ↔ `executioner`): ability locked — turn is not wasted, input re-opens

Duration tracking via `tick_turn()` — called after each enemy-turn sequence. Kill hook via `on_enemy_killed()` — triggers Clean Cut payout.

**Signals emitted:** `crest_gained(amount)`

---

#### `EnemyTurnSystem` — Enemy turn execution loop
Child node created by `CombatManager._init_systems()`. Runs all enemy turns in sequence. Dependencies injected via `init(player_state, combat_panel)`.

**What it handles:**
- Iterates `active_enemies`, skipping null / broken / invalid entries
- Hesitate check: if `is_hesitating`, clears flag and skips that enemy's action
- Erratic miss: 30% chance to miss entirely if `is_erratic`
- Damage pipeline: calls `player_state.apply_incoming(raw, attacker)`, then `player_state.take_damage(dealt)` if not blocked
- Royal Aegis tracking: connects to `player_state.aegis_fired` signal, sets tooltip and blocks the damage-taken call
- Player death detection: returns `true` if HP hits 0 (checked by CombatManager)
- Calls `player_state.clear_turn_buffs()` at end of all enemy turns

**Returns:** `bool` — `true` if player died, `false` otherwise.

---

#### `MoraleBreakSystem` — Break control sequence
Child node created by `CombatManager._init_systems()`. Handles the morale-break control phase when one or more enemies hit 0 morale. Dependency injected: `combat_panel`.

**What it handles:**
- `handle_pending(pending, active_enemies)` — drains the pending array in a while loop. New entries appended during execution (chain breaks) are automatically processed because the array is shared by reference.
- `_do_sequence(broken, active_enemies)`:
  1. Calls `broken.get_break_actions()` to get the enemy's moveset
  2. Calls `combat_panel.enter_morale_break(actions)` — repopulates action buttons with enemy moves
  3. Awaits `combat_panel.break_confirmed` signal — player chooses an action and target
  4. Calls `combat_panel.exit_morale_break()` and executes the chosen action
  5. Waits 0.3s, then calls `broken.die()` (the psychological break is fatal)
- `_execute(action, target_idx, source, active_enemies)` — applies the chosen action's damage and morale effects to the target

**Supports chain breaks:** if executing a break action deals morale damage that breaks another enemy, the new entry lands in the same pending array and gets processed in the same while loop.

---

#### `CombatPanel` — UI layer and player input
Attached to `combat_panel.tscn`. The entire bottom panel UI. Handles all keyboard input, visual state, and player-facing signals.

**What it handles:**
- Keyboard input: Z/X/C (action select), Q/W/E (target), A (authority), 1/2/3 (stance force), Enter (confirm)
- Action selection and tooltip display, including dual-stance combo identity text
- Enemy targeting with visual feedback (card highlight)
- Authority submenu: fade in/out animation, requires 3 Crest
- Crest segment display with pop-in animation
- Cycle timer display with pulse animation
- Stance queue display — delegates to `StanceQueue`
- Break mode: repopulates buttons with enemy moves, awaits `break_confirmed`
- `_refresh_stance_display()` — updates all button labels based on current primary stance
- `get_active_ability(slot)` — returns ability dict `{id, name, desc}` for current primary stance
- HP bar tween animation
- `gain_crest(amount)` — adds Crest and refreshes display

**Signals emitted:** `action_confirmed(action_id, target_index)`, `authority_used(stance)`, `break_confirmed(action, target_index)`

**Assets (Inspector):** `panel_bg` (1280×274 px), `princess_portrait` (64×64 px)

---

#### `StanceQueue` — Rotating stance state
Node inside `combat_panel.tscn`. Manages the fixed 3-slot rotating queue `[sovereign, ambassador, executioner]`.

**What it handles:**
- `get_primary()` / `get_secondary()` — read current slots
- `cycle()` — pops front, appends to back
- `force_primary(stance)` — rotates until desired stance is at front (used by Authority)
- `randomize_start()` — random offset on battle start
- `_refresh_pills()` — pushes stance + role + icon to each `StancePill`

**Assets (Inspector):** `sovereign_icon`, `ambassador_icon`, `executioner_icon` (all 32×32 px)

---

#### `StancePill` — Single stance display widget
Scene `stance_pill.tscn`. Three instances inside `StanceQueue`. Displays one stance with role-based visual style.

**Roles:** `primary` (gold border, full opacity, brightness flash on change), `secondary` (dimmed, 0.75 opacity), `queued` (near-invisible, 0.4 opacity). Style applied via `StyleBoxFlat` override at runtime.

---

#### `ActionButton` — Action/ability button widget
`Button` subclass with `action_id`, `key_hint`, and `icon_texture` exports. Three instances in `ActionsBlock`. Has `name_label`, `cost_label` children.

- `set_selected(bool)` — scale punch animation (0.90 → 1.0, TRANS_BACK)
- `set_on_cooldown(turns)` — disables and shows cooldown text

**Assets (Inspector):** `icon_texture` (32×32 px per button)

---

#### `EnemyCard` — Per-enemy UI card
Scene `enemy_card.tscn`. Spawned dynamically by `CombatManager` per enemy. Shows HP bar, morale bar, intent, and targeting state.

**What it handles:**
- `setup(definition, index)` — initializes all labels and bar max values from an `EnemyDefinition`
- `update_hp(current, maximum)` — tweened bar + red flash on damage
- `update_morale(current, maximum)` — tweened bar + gold flash + color recodes by pct + calls `set_broken()` at 0
- `update_intent(action, player_wit)` — shows full text at Wit ≥ 3, vague preview below
- `set_targeted(bool)` — red border + scale punch inward
- `set_broken()` — purple border, "Awaiting command", purple flash + elastic scale pop

**Signal emitted:** `card_clicked(index)`

---

#### `StancePanel` — Stance display + combat dialogue host
Scene `stance_panel.tscn`. Attached script `stance_panel.gd`. Houses the rotating stance pills, Authority button, and the dialogue widget used for blocking narrative moments.

**What it handles:**
- Exposes `stance_queue: StanceQueue` and `authority_btn: Button` for CombatManager/CombatPanel to reference
- **Dialogue system:** `begin_dialogue(lines: Array) -> void` — awaitable, plays lines sequentially with typewriter effect. Each dict: `{ "text", "portrait" (optional Texture2D) }`
- Portrait shown left of text; hidden when no portrait provided
- Player presses **Enter or Space** to skip typewriter or advance to next line; auto-dismisses after 4 seconds
- Emits `dialogue_finished` when all lines complete
- `dismiss_dialogue()` — force-close (e.g. on battle end)
- `_dialogue_panel` hidden by default; shown only during dialogue

---

#### `ActionPanel` — Standalone action/ability button panel
Scene `action_panel.tscn`. Script `action_panel.gd`. Alternative layout to the inline ActionsBlock in CombatPanel — 5 HBoxContainers each with a cursor TextureRect + Button.

**What it handles:**
- Focus cursor: the TextureRect in each row shows only when its button has keyboard focus or mouse hover; hidden otherwise
- `setup(equipped: Array)` — populates 4 ability buttons from equipped loadout
- `refresh(states: Array)` — per-turn label/disabled updates
- Emits `basic_pressed()` and `ability_pressed(slot: int)`

---

#### `CombatManager` — Turn orchestrator
Attached to `combat_manager.tscn`. Thin orchestrator. Creates and wires all subsystems, spawns enemies and cards, runs the turn loop.

**What it handles:**
- `_init_systems()` — instantiates PlayerState, AbilitySystem, EnemyTurnSystem, MoraleBreakSystem as child nodes and injects all dependencies
- `start_battle(enemy_scenes: Array)` — takes an array of `PackedScene`, instantiates one `EnemyController` per entry, spawns EnemyCard UI nodes, wires all per-enemy signals, randomizes starting stance, begins player turn
- `_begin_player_turn()` — rolls enemy intents, enables player input
- `_on_action_confirmed()` — dispatches to AbilitySystem, runs MoraleBreakSystem, runs EnemyTurnSystem, loops back to player turn. All async with await.
- Morale threshold callbacks (`_on_threshold_crossed`) — tooltip updates, intent exposure at 50%
- `_on_morale_broken` — queues enemy into `_pending_morale_breaks`
- `_on_enemy_died` — nulls the slot, triggers `_on_battle_won` once all slots are null
- **`show_combat_dialogue(lines: Array)`** — sets phase to `DIALOGUE`, disables player input, awaits `stance_panel.begin_dialogue()`, restores state
- Win/lose screens — 0.5s delay then shows VictoryScreen / GameOverScreen

**Turn phases:** `PLAYER`, `ENEMY`, `MORALE_BREAK`, `RESOLVING`, `DIALOGUE`

**Inspector exports:** `zone_bg: Texture2D`, `stance_panel: StancePanel` (wire to StancePanel node)

**Systems are pluggable** — swap any class instantiated in `_init_systems()` without touching the rest of the manager.

---

#### `GameOverScreen` / `VictoryScreen`
CanvasLayer overlays at layer 10. Hidden by default. `show_defeat()` / `show_victory(epitaph)` make them visible. Restart button calls `get_tree().reload_current_scene()`.

---

### Signal Architecture
```
PlayerState       → hp_changed(current, maximum)      → CombatPanel.update_hp()
PlayerState       → aegis_fired(stored)               → EnemyTurnSystem._on_aegis_fired()
AbilitySystem     → crest_gained(amount)              → CombatPanel.gain_crest()

EnemyController   → hp_changed(current, maximum)      → EnemyCard.update_hp()
EnemyController   → morale_changed(current, maximum)  → EnemyCard.update_morale()
EnemyController   → intent_selected(action)           → EnemyCard.update_intent()
EnemyController   → threshold_crossed(pct)            → CombatManager._on_threshold_crossed()
EnemyController   → morale_broken                     → CombatManager._on_morale_broken()
EnemyController   → died                              → CombatManager._on_enemy_died()
EnemyController   → died                              → AbilitySystem.on_enemy_killed()

EnemyCard         → card_clicked(index)               → CombatPanel.target_enemy()

CombatPanel       → action_confirmed(id, target)      → CombatManager._on_action_confirmed()
CombatPanel       → authority_used(stance)            → CombatManager._on_authority_used()
CombatPanel       → break_confirmed(action, target)   → MoraleBreakSystem (awaited)
```

---

### Turn Loop
```
start_battle(enemy_list)
  → _init_systems() (first call only)
  → spawn EnemyController nodes + EnemyCard UI
  → wire signals
  → randomize_start() + _refresh_stance_display()
  → [optional] show_combat_dialogue(battle_start lines)
  → _begin_player_turn()

_begin_player_turn()
  → for each enemy: select_intent()
  → set phase = PLAYER, enable input

_on_action_confirmed(action_id, target_index)
  → dispatch to AbilitySystem.execute_basic/execute_ability
  → if pending morale breaks: await MoraleBreakSystem.handle_pending()
  → if battle_over: return
  → await 0.6s
  → await EnemyTurnSystem.run() → returns bool (player died)
  → AbilitySystem.tick_turn()
  → if player died: await _on_battle_lost(); return
  → if pending morale breaks: await MoraleBreakSystem.handle_pending()
  → if battle_over: return
  → await 0.4s
  → _begin_player_turn()

show_combat_dialogue(lines)          ← can be called at any phase boundary
  → save prev_phase
  → phase = DIALOGUE, disable input
  → await stance_panel.begin_dialogue(lines)
  → restore phase, re-enable input if PLAYER
```

---

### Combat Panel Scene Tree
```
CombatPanel (CanvasLayer) — combat_panel.gd
├── PanelBg (TextureRect)          ← @export panel_bg texture slot
└── PanelContainer (VBoxContainer)
    ├── RowTop (HBoxContainer)
    │   ├── PrincessBlock (VBoxContainer)
    │   │   ├── Portrait (TextureRect)  ← @export princess_portrait texture slot
    │   │   ├── HPBar (ProgressBar)
    │   │   └── CrestSegments (HBoxContainer)  ← 5 ColorRect segments
    │   ├── StanceBlock (VBoxContainer)
    │   │   ├── StanceQueue (HBoxContainer) — stance_queue.gd
    │   │   │   ├── PillPrimary (StancePill scene)
    │   │   │   ├── PillSecondary (StancePill scene)
    │   │   │   └── PillQueued (StancePill scene)
    │   │   ├── AuthorityBtn (Button)
    │   │   ├── AuthoritySubmenu (VBoxContainer)
    │   │   └── CycleTimer (HBoxContainer)  ← 2 dot ColorRects + label
    │   └── ActionsBlock (VBoxContainer)
    │       ├── ActionBasic (Button) — action_button.gd  [Z]
    │       ├── ActionAbility1 (Button) — action_button.gd  [X]
    │       └── ActionAbility2 (Button) — action_button.gd  [C]
    └── RowBottom (HBoxContainer)
        ├── EnemiesBlock (HBoxContainer)    ← EnemyCard nodes spawned here
        ├── AbilitiesBlock (VBoxContainer)  ← reserved for ability sidebar
        └── TooltipBar (Label)
```

---

### Project File Structure (current)
```
res://
├── Assets/
│   ├── princess_sprite-Sheet.png
│   ├── princess.png
│   ├── Guard_knight.png               ← shared placeholder sprite (all enemies)
│   ├── panelbg.png
│   ├── frame.png
│   ├── zone1.png                      ← Zone 1 background
│   ├── titlecard.png
│   ├── ActionPanel_bg.png
│   ├── Action_button.png
│   ├── StancePanel_bg.png
│   ├── PlayerPanel_bg.png
│   ├── PlayerHealthBarFull.png
│   ├── PlayerHealthBarEmpty.png
│   ├── crest_icon.png
│   ├── Sovereign_icon.png
│   ├── Ambassador_icon.png
│   ├── Executioner_icon.png
│   ├── Fonts/
│   │   └── digitalt-font/
│   │       └── Digitalt-04no.ttf      ← UI font (replaces Motion Control)
│   └── sounds/
│       ├── button_click.mp3
│       ├── button_hover.mp3
│       ├── TheJourney.mp3
│       ├── Incessant_hunt.mp3
│       └── memoir.mp3
├── Dialogue/
│   └── intro.json
├── Resources/
│   ├── EnemyDefinition.gd             ← all enemy data in one class
│   ├── enemy_action.gd                ← action + weight + threshold
│   ├── EnemyPassive.gd                ← passive effect
│   ├── loot_table.gd                  ← future XP/drop system
│   └── Enemies/
│       ├── def_gate_warden.tres
│       ├── def_barracks_cohort.tres
│       ├── def_royal_enforcer.tres
│       └── def_gate_captain.tres
├── Scenes/
│   ├── title_screen.tscn              ← entry point
│   ├── intro.tscn
│   ├── zone_1.tscn                    ← 5 fights, full zone flow
│   ├── combat_manager.tscn
│   ├── combat_panel.tscn
│   ├── stance_panel.tscn              ← stance pills + dialogue widget
│   ├── action_panel.tscn              ← 5-button action panel
│   ├── enemy_card.tscn
│   ├── stance_pill.tscn
│   ├── game_over_screen.tscn
│   ├── victory_screen.tscn
│   ├── memoir.tscn
│   ├── DialoguePanel.tscn             ← dialogue text widget (used by stance_panel)
│   ├── DialogueController.tscn        ← intro JSON dialogue controller
│   └── Enemies/
│       ├── GateWarden.tscn
│       ├── BarracksCohort.tscn
│       ├── RoyalEnforcer.tscn
│       └── GateCaptain.tscn
└── Scripts/
    ├── combat_manager.gd              ✅ orchestrator (DIALOGUE phase)
    ├── combat_panel.gd                ✅ UI + input
    ├── stance_panel.gd                ✅ stance display + blocking dialogue
    ├── action_panel.gd                ✅ 5-button action panel
    ├── enemy_controller.gd            ✅ enemy runtime state
    ├── enemy_card.gd                  ✅ per-enemy UI card
    ├── stance_queue.gd                ✅ rotating stance queue
    ├── stance_pill.gd                 ✅ single stance widget
    ├── action_button.gd               ✅ action/ability button
    ├── player_state.gd                ✅ HP + buff state
    ├── ability_system.gd              ✅ all ability logic
    ├── enemy_turn_system.gd           ✅ enemy turn loop
    ├── morale_break_system.gd         ✅ break control flow
    ├── DialogueController.gd          ✅ intro JSON dialogue only
    ├── game_state.gd                  ⚠️ autoload singleton (no disk persistence)
    ├── zone_1.gd                      ✅ full zone orchestration
    ├── memoir.gd                      ✅ post-fight stat/journal screen
    ├── title_screen.gd                ✅
    ├── intro.gd                       ✅
    ├── game_over_screen.gd            ✅ defeat overlay
    └── victory_screen.gd              ✅ kill screen overlay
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
