# Princess Abilities — Design & Implementation Reference

---

## Currently Implemented Abilities

### Basic Actions (always available, no cost)

| Primary | Secondary | Action Name | Effect |
|---|---|---|---|
| Sovereign | any | **Brace** | `player_state.bracing = true` — damage halved this turn |
| Sovereign | Ambassador | **Brace [Counter-Control]** | Brace + attackers lose Morale on hit |
| Sovereign | Executioner | **Brace [Iron Bulwark]** | Brace + auto-retaliate for 8 damage |
| Ambassador | any | **Unsettle** | 15 Morale damage to target |
| Ambassador | Sovereign | **Unsettle [Fortress]** | Unsettle + raises ambassador_defense this turn |
| Ambassador | Executioner | **Unsettle [Burst]** | Unsettle + bonus 15 HP damage if a Morale threshold is crossed |
| Executioner | any | **Strike** | 20 + (Fervor × 2) HP damage; consumes stored Royal Aegis bonus |
| Executioner | Sovereign | **Strike [Escape Hatch]** | Strike + heals 40% of damage dealt |
| Executioner | Ambassador | **Strike [Manipulator]** | Strike + 10 Morale damage side effect |

### Active Abilities (equipped per stance, costs vary)

| Ability ID | Stance | Name | Effect | Cost |
|---|---|---|---|---|
| `iron_crown` | Sovereign | **Iron Crown** | 20% damage reduction for 2 turns | Free |
| `royal_aegis` | Sovereign | **Royal Aegis** | Negate next hit entirely; store its damage as Strike bonus (cap 150%) | Free |
| `silver_tongue` | Ambassador | **Silver Tongue** | Deal 15% of target's max Morale as Morale damage | Free |
| `fracture` | Ambassador | **Fracture** | Double all Morale damage taken by target for 2 turns | Free |
| `first_blood` | Executioner | **First Blood** | Next damage source (any type) deals 1.5× | Free |
| `clean_cut` | Executioner | **Clean Cut** | Next kill grants 1 Crest | Free |

> **Design principle:** Crest exists solely to fuel Authority (force a stance). Abilities are always free. Cooldowns and turn locks are the only gates on ability use.

### State Tracking (AbilitySystem internal)

| Variable | Set by | Cleared by |
|---|---|---|
| `_fracture_target` | `fracture` | `tick_turn()` after 2 turns or `reset()` |
| `_fracture_turns` | `fracture` | `tick_turn()` countdown |
| `_first_blood_ready` | `first_blood` | `_consume_first_blood()` on any damage |
| `_clean_cut_ready` | `clean_cut` | `on_enemy_killed()` |
| `royal_aegis_active` / `stored` | `royal_aegis` | `apply_incoming()` when hit lands |
| `iron_crown_turns` | `iron_crown` | `clear_turn_buffs()` each enemy turn |

---

## Unimplemented — Designed Abilities

Pulled from the main GDD. These exist as design only — no code yet.

### Sovereign

| Level | Ability | Description |
|---|---|---|
| 9 | **Unyielding** | If HP drops below 25%, gain a free Authority use that costs no Crest |
| 14 | **Sovereign's Decree** | Force all enemies to target her for 1 turn — Morale damage taken is doubled back at them |
| 20 | **Undying Throne** | Once per battle, survive a killing blow with 1 HP and refill Crest Gauge. Requires damage taken in last 2 turns. |
| 28 | **The Crown Bleeds** | Passive — every hit absorbed fills the Crest Gauge slightly |

### Ambassador

| Level | Ability | Description |
|---|---|---|
| 9 | **Puppet's String** | When an enemy is controlled, they perform TWO actions instead of one before dying |
| 14 | **Shatter** | AoE Morale attack — all enemies lose 20% Morale simultaneously |
| 20 | **The Ambassador's Gambit** | Sacrifice 50% of Crest Gauge to instantly break one enemy's Morale to 0 |
| 28 | **Long Live the Queen** | Controlled enemies serve for 2 full turns before collapsing. Requires Ambassador Morale damage dealt this battle. |

### Executioner

| Level | Ability | Description |
|---|---|---|
| 9 | **Sentence** | Mark a target — next Executioner attack against them deals 40% bonus damage |
| 14 | **Massacre** | If 2+ enemies are killed in the same turn, deal splash damage to remaining enemies |
| 20 | **Headsman's Ritual** | Charge for one turn — next attack ignores all enemy defense stats entirely |
| 28 | **Regicide** | Once per battle, one attack deals 30% of target's max HP. Requires Sentence applied first. |

### Dual-Stance Combos

| Combination | Level | Ability | Description |
|---|---|---|---|
| Sovereign + Ambassador | 12 | **Sovereign's Trap** | Bait an enemy into attacking, then seize Morale control mid-strike |
| Ambassador + Executioner | 18 | **Whisper & Cut** | Fracture a target's Morale then execute them in the same turn — skips the usual 2-turn setup |
| Executioner + Sovereign | 24 | **The Last Wall** | Tank a hit for 0 damage and immediately counter with an Executioner finisher |

---

## Design Proposals — Loop Improvements

> Ideas to make the stance system more enjoyable. No code — design concepts only.

---

### Core Diagnosis: The "Feels Bad" Loop

Current friction points:

1. **The Queue is Punishment, Not a Puzzle.** Auto-cycling feels like something done *to* the player. "Oh no, I'm in Ambassador, I wanted Executioner." The player waits for the right stance — passive and frustrating.
2. **Abilities are Passive Stat Modifiers.** `Iron Crown` (20% reduction) and `Clean Cut` (small crest gain) are powerful but boring to activate. They don't *feel* like a princess imposing her will.
3. **Lack of "What If?" Moments.** Abilities have one clear, optimal use case. No room for creative, suboptimal-but-fun experimentation that leads to memorable stories.

The goal: transform the player from a *victim of the queue* into a *conductor of chaos* who uses the queue as an instrument.

---

### Category 1: Make the Queue a Playground

#### Idea 1.1: Combo Chaining — The Core Enjoyment Loop
Reward the player for *riding the queue* instead of fighting it.

- **Mechanic:** Every time you take a basic action that matches your Secondary stance's "personality," you gain a small, stacking benefit.
- **Example:** Primary = Sovereign, Secondary = Ambassador. You use **Brace**. Game says: *"Sovereign+Ambassador Combo (1): +5% Morale damage on your next Unsettle."* Next turn cycles to Ambassador+Executioner. You use **Unsettle** and get a bonus. Counter resets if you use Authority or break the pattern.

**Why it works:** Turns the forced cycle into a rhythm game. Players plan 2–3 turns ahead not to survive, but to maximize the chain. Feels like mastery.

---

#### Idea 1.2: Overflow — When the Wrong Stance is Right
Give the "wrong" stance a situational benefit.

- **Mechanic:** If you use a Basic Action that is *ineffective* against the current enemy (e.g. Unsettle on a mindless beast), you gain +1 Crest. Flavor: *"She is adapting. Studying."*

**Why it works:** Removes the "wasted turn" feeling. Every turn is a choice: do the optimal thing, or bank Crest for a bigger play later.

---

#### Idea 1.3: Stance-Specific Queue Manipulation Abilities

| Replace... | With (Active, 2-turn cooldown) | Effect |
|---|---|---|
| `Iron Crown` (passive DR) | **Sovereign — "Edict of Delay"** | Next auto-cycle is postponed by 1 turn. Stay in current Primary. |
| `Fracture` (just a debuff) | **Ambassador — "Gaslight"** | Swap the positions of Secondary and Queued stances. |
| `First Blood` (first crit) | **Executioner — "The Shortcut"** | Instantly cycle the queue. Next Basic Action this turn treated as the new Primary's. |

---

### Category 2: Give Abilities Personality & Secondary Costs

#### Idea 2.1: Abilities with Stance Locks
Creates commitment and consequence.

- **Example (Executioner): "Headsman's Vow"** — For 3 turns, all Basic Actions are **Strike** regardless of Primary stance. Cost: cannot use Ambassador abilities during this time; Crest gain halved.

**Why it works:** Powerful, risky "tempo" play. Trading long-term flexibility for short-term damage. You feel like you've chosen a dangerous path.

---

#### Idea 2.2: Gambit Abilities (High Risk, High Reward)
Abilities that can backfire spectacularly.

- **Example (Ambassador): "Usurper's Whispers"** — Attempt to instantly break an enemy's Morale.
  - If successful: control them for 2 turns.
  - If their Morale is above 25%: attempt fails, *and* that enemy gains +1 AP and enrages for 2 turns.

**Why it works:** The "oh no" on failure is as memorable as the "YES" on success.

---

#### Idea 2.3: Synergy Abilities that Break the Rules

| Combination | Level | Ability | Effect |
|---|---|---|---|
| Sovereign + Ambassador | 12 | **"Coup d'État"** | Your Primary is Sovereign but Basic Action is Unsettle; Secondary is Executioner but ability is from Ambassador. A deliberate rules violation. |
| Ambassador + Executioner | 18 | **"The Long Con"** | Target enemy: for next 3 turns, Morale damage also deals 50% as HP damage. When it breaks, it dies instantly. |
| Executioner + Sovereign | 24 | **"Unkillable Queen"** | Next Strike deals 50% damage but grants a shield equal to 100% of damage dealt. While shield holds, next auto-cycle costs no Crest. |

---

### Summary

| Problem | Solution | Player Feeling |
|---|---|---|
| Queue feels like punishment | Combo Chaining + Overflow | "I'm a genius for planning this chain." |
| Abilities are passive and boring | Stance Locks, Gambits, Rule-Breaking Synergies | "That was a crazy risk. Let's do it again." |
| No room for experimentation | "What If?" abilities with situational triggers | "I wonder what happens if I try *this*..." |

**Most important change:** Idea 1.1 (Combo Chaining). It fundamentally shifts the player's relationship with the queue from passive frustration to active mastery. Everything else layers on top of that.


Princess Abilities — Final Design Document
All approved ideas from the conversation
No code — design specifications only

📋 Document Overview
This document consolidates all ability system ideas that were approved during the discussion. These changes are intended to make the gameplay loop more enjoyable while respecting the game's linear, narrative-driven structure.

Category	Status
Ability Chaining (C.1)	✅ APPROVED
Post-Boss Unlocks (A.1)	✅ APPROVED
Combat Milestone Unlocks (A.2)	✅ APPROVED — Acts II–IV only
4-Slot Fixed Loadout (D.8)	✅ APPROVED
Basic Actions Always Work (D.2)	✅ APPROVED
Stance-Locked Keyword (D.4)	✅ APPROVED
War Table in Memoir (D.5)	✅ APPROVED
Cooldown System (D.6)	✅ APPROVED
Set Bonuses (D.7)	✅ APPROVED
Executioner Set Bonus V2	✅ APPROVED
No War Table Warnings	✅ APPROVED
Final Blow Choice (C.3)	❌ REJECTED
Ability Weight System (B.2)	❌ REJECTED
Core Philosophy
The stance queue is not a punishment — it is an instrument. The player transforms from a victim of the queue into a conductor of chaos who uses the queue to create devastating chains and combinations.

Every choice has weight. Every unlock feels earned. Every battle lets the player hear their instrument sing.

Part 1: Ability Acquisition
1.1 Post-Boss "Moments of Clarity" (A.1)
After every boss fight, the game enters a special narrative state — a hand-drawn panel sequence where the princess reflects on what just happened. The player chooses which ability to unlock from a small set.

How it works:

Boss defeated → Kill screen fades

Screen holds on a hand-drawn panel of the princess standing over the body

2-3 text options appear, each representing a different lesson learned from the fight

Player clicks one → Unlocks corresponding ability

Each boss offers a different set of choices based on the fight's themes

Example — After Sergeant Maren (Tutorial Boss):

Panel: The princess stands over Maren's body. Blood on her cheek. Face flat.

Text options:

"She endured. I learned how." → Unlock Edict of Delay (Sovereign)

"She feared nothing. I learned why." → Unlock Silver Tongue (Ambassador)

"She died. I learned speed." → Unlock The Shortcut (Executioner)

Why it works:

Each unlock is a narrative choice, not a menu optimization

The player reflects with the princess — reinforces the tone

No two playthroughs unlock abilities in the same order

Replayability — try different choices to build different princesses

1.2 Combat Milestone Unlocks (A.2) — Acts II–IV Only
Since enemies don't respawn, milestones are based on unique combat achievements within the linear path. The game tracks these silently and triggers an unlock at the next narrative beat.

How it works:

Each ability has a one-time achievement condition that can only be completed in a specific fight or sequence

When the condition is met, a kill screen variation appears immediately or at the next rest moment

The achievement is guaranteed if the player attempts it — no grinding

Examples (each can only happen once per playthrough):

Ability	Unlock Condition	When It Triggers
"Usurper's Whispers"	Break the Morale of the Barracks Captain using only Ambassador actions	Immediately after the Barracks fight
"Headsman's Vow"	Kill 3 enemies in a single turn using Massacre	During the victory screen of that fight
"The Long Con"	Have a Morale-broken enemy kill two of their allies before dying	After the fight where this occurs
Why it works:

No grinding — the linear path guarantees the opportunity

Encourages playstyle expression during fights

Each unlock feels like proof of skill rather than a participation trophy

The game is teaching you — "You just did something cool. Here's a tool to do it again."

⚔️ Part 2: Ability Chaining (C.1)
2.1 Rhythm Tags
Each ability has a hidden rhythm tag:

Tag	Color	Associated Stances
Slash	Red	Executioner (primary), Sovereign (secondary)
Taunt	Silver	Ambassador (primary), Executioner (secondary)
Command	Gold	Sovereign (primary), Ambassador (secondary)
2.2 Chaining Rule
Using abilities with alternating rhythm tags provides bonuses.

Chain Length	Bonus
2 in a row (alternating)	+1 Crest
3 in a row (alternating)	Next ability cooldown reduced by 1
4+ in a row (alternating)	Free Basic Action next turn (no turn cost)
Breaking the chain: Using the same rhythm tag twice in a row resets the chain counter.

2.3 Visual Feedback
Event	UI Feedback
Chain of 2	Button glow (matching tag color), soft chime
Chain of 3	Screen edge flash, stronger chime
Chain of 4+	"CHAIN!" text popup, unique audio sting
2.4 Interaction with Stance Mismatch
Chaining is based on Rhythm Tag only — independent of stance. A player can maintain a chain even while suffering mismatch penalties, creating interesting tension:

"Do I use the ability that continues my chain (correct rhythm) but suffers mismatch penalty? Or do I use a Basic Action (always available, no penalty) and break my chain?"

Part 3: 4-Slot Fixed Loadout (D.8)
3.1 Core Rules
Rule	Description
Number of slots	4 fixed ability slots
Stance restriction at equip	None — any ability in any slot
Abilities in combat	Fixed regardless of current Primary stance
Basic Actions	Brace / Unsettle / Strike — always work, no penalty
3.2 Mismatch Penalty
If the player uses an ability whose Stance Tag differs from current Primary stance:

Mismatch Type	Relationship	Penalty
Adjacent	Sovereign ↔ Ambassador ↔ Executioner (neighbors in queue)	50% reduced effectiveness
Opposite	Sovereign ↔ Executioner (opposite ends of queue)	Ability fails entirely, turn wasted
Flavor text on failure:

"She is not ready. The stance betrays the motion."

3.3 Stance-Locked Keyword (D.4)
Ultimate abilities have the Stance-Locked keyword. They can only be used when Primary matches their Stance Tag. Otherwise, they are greyed out in the UI and cannot be selected.

Examples:

Regicide (Executioner, Stance-Locked)

Long Live the Queen (Ambassador, Stance-Locked)

Why this exists: Preserves the identity of ultimate abilities. Prevents degenerate strategies. Gives players a reason to still care about stance for their biggest moves.

⏱️ Part 4: Cooldown System (D.6)
4.1 Base Cooldown Values
Ability Type	Cooldown	Examples
Basic stance abilities	2 turns	Iron Crown, Silver Tongue, First Blood
Advanced abilities	3 turns	Fracture, Clean Cut, Edict of Delay
Gambit abilities	4 turns	Usurper's Whispers, Ambassador's Gambit
Ultimate abilities	Once per battle	Regicide, Long Live the Queen
4.2 Playtest Notes
Start with these values, adjust based on feel:

What to watch	Adjustment direction
Players waiting too long (boredom)	Reduce cooldowns by 1
Abilities available too often (no decisions)	Increase cooldowns by 1
Executioner set bonus feels overpowered	Keep V2 (once per round limit)
Players avoid Stance-Locked ultimates	Remove Stance-Locked or reduce penalty
4.3 UI Display
Each ability button shows remaining cooldown turns as a small number

Greyed out at 30% opacity when on cooldown

Cooldown ticks down at the end of each player turn

Part 5: Set Bonuses (D.7)
If the player equips all 4 abilities from the same stance, they gain a powerful set bonus passive.

5.1 Sovereign Set Bonus — "The Unmovable Crown"
Effect: After using a Sovereign ability (even with mismatch penalty), gain 1 stack of Unyielding (max 3 stacks). At 3 stacks, the next hit she takes is reduced to 0 damage. Stacks reset after triggering.

Visual feedback: Crown icon fills one segment per stack. At 3 stacks, crown glows gold.

5.2 Ambassador Set Bonus — "The Web Weaves Itself"
Effect: Whenever an enemy's Morale changes (up or down), all other enemies lose 3% of their current Morale. This can trigger chain reactions.

Visual feedback: Silver thread particles connect all enemies on Morale change. Chain reactions show cascading thread effects.

5.3 Executioner Set Bonus — "The Bloody Momentum" (V2)
Effect: If an enemy dies after using an Executioner ability, gain an extra turn. Once per round.

Rule	Detail
Trigger	Enemy HP reaches 0 as a direct result of an Executioner ability
Reward	One additional player turn immediately after current turn ends
Limitation	Once per round (resets at start of each new round of combat)
Stacking	Cannot chain extra turns — if she kills again during extra turn, no second extra turn
Mismatch interaction	If Executioner ability fails due to major mismatch, no kill → no extra turn
Visual feedback:

Extra turn granted: Screen flash (red/gold), text popup "BLOODY MOMENTUM"

Extra turn active: Turn counter shows "+1" next to round number

Once per round used: Set bonus icon dims until next round

5.4 Mixed Stance Bonuses
If the player does not equip all 4 from the same stance, they get smaller bonuses based on the majority stance.

Majority (2+ abilities)	Bonus
Sovereign (2+)	Each Brace restores 2% HP
Ambassador (2+)	Each Unsettle gives +2% Morale damage on next attack
Executioner (2+)	Killing an enemy restores 1 Crest
No majority (2-1-1 split)	+5% to all Basic Action effectiveness

Part 6: War Table (Inside Memoir Scene)
6.1 Location
The War Table is a tab or panel inside the existing Memoir scene (post-fight journal screen). No separate menu. No exploration required.

6.2 Layout
text
┌─────────────────────────────────────────────────────────────┐
│                        M E M O I R                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│   ┌─────────────┐    ┌─────────────────────────────────┐   │
│   │             │    │  Journal entry text...          │   │
│   │  [Princess  │    │                                 │   │
│   │   Portrait] │    │  — Entry X                      │   │
│   └─────────────┘    └─────────────────────────────────┘   │
│                                                             │
│   Kills this fight: X          Total kills: X              │
│                                                             │
│   ┌─────────────────────────────────────────────────────┐   │
│   │                    [ WAR TABLE ]                    │   │
│   │                                                     │   │
│   │   Equipped Abilities (4/4)          Set Bonus       │   │
│   │   ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐   ┌───┴───┐│
│   │   │Ability1│ │Ability2│ │Ability3│ │Ability4│   │ Bonus ││
│   │   │[Stance]│ │[Stance]│ │[Stance]│ │[Stance]│   │ Name  ││
│   │   └────────┘ └────────┘ └────────┘ └────────┘   │       ││
│   │                                                     │   │
│   │   Unlocked Abilities (drag to equip)               │   │
│   │   ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐      │   │
│   │   │ Iron   │ │ Silver │ │ Clean  │ │ Edict  │      │   │
│   │   │ Crown  │ │ Tongue │ │ Cut    │ │ Delay  │      │   │
│   │   │[Sov]   │ │[Amb]   │ │[Exec]  │ │[Sov]   │      │   │
│   │   └────────┘ └────────┘ └────────┘ └────────┘      │   │
│   │                                                     │   │
│   └─────────────────────────────────────────────────────┘   │
│                                                             │
│                                          [ BACK ]           │
└─────────────────────────────────────────────────────────────┘
6.3 Interaction Rules
Action	Result
Click equipped ability slot	Removes ability, returns it to unlocked pool
Click unlocked ability	Equips to first empty slot
Drag unlocked ability to specific slot	Equips to that slot
Click [BACK]	Saves loadout, exits Memoir, continues game
Important:

No confirmation dialog

Changes save immediately when [BACK] is pressed

No warning text about missing stance abilities — players learn mismatch penalties through gameplay

Set bonus preview updates live as abilities are dragged

6.4 Visual Cues
Element	Visual
Sovereign abilities	Gold border / icon
Ambassador abilities	Silver border / icon
Executioner abilities	Rust/iron border / icon
Stance-Locked keyword	Small locked crown icon
Set bonus preview	Lives in top-right of War Table panel
Part 7: Summary Tables
7.1 Ability Tags Reference
Tag Type	Values	Purpose
Stance Tag	Sovereign / Ambassador / Executioner	Determines mismatch penalty
Rhythm Tag	Slash / Taunt / Command	Used for chaining
Stance-Locked	Boolean	Ultimate abilities only usable in matching stance
7.2 Mismatch Penalty Reference
Current Primary	Ability Stance	Penalty
Sovereign	Sovereign	None (correct stance)
Sovereign	Ambassador	Adjacent — 50% effectiveness
Sovereign	Executioner	Opposite — complete failure
Ambassador	Ambassador	None (correct stance)
Ambassador	Sovereign	Adjacent — 50% effectiveness
Ambassador	Executioner	Adjacent — 50% effectiveness
Executioner	Executioner	None (correct stance)
Executioner	Ambassador	Adjacent — 50% effectiveness
Executioner	Sovereign	Opposite — complete failure
7.3 Set Bonus Reference
Loadout	Bonus	Limitation
4 Sovereign	Stack damage reduction (3 stacks → next hit 0 damage)	Stacks reset after trigger
4 Ambassador	Morale contagion (any Morale change affects all enemies by 3%)	No limit
4 Executioner	Extra turn on Executioner kill	Once per round
2+ Sovereign (mixed)	Each Brace restores 2% HP	No limit
2+ Ambassador (mixed)	Each Unsettle gives +2% Morale damage on next attack	No limit
2+ Executioner (mixed)	Killing an enemy restores 1 Crest	No limit
No majority (2-1-1)	+5% to all Basic Action effectiveness	No limit
7.4 Cooldown Reference
Ability Type	Cooldown
Basic stance abilities	2 turns
Advanced abilities	3 turns
Gambit abilities	4 turns
Ultimate abilities	Once per battle
Executioner set bonus extra turn	Once per round
Part 8: Implementation Checklist
Phase 1 — Core Systems
4-slot fixed loadout system

Mismatch penalty logic (adjacent vs opposite)

Stance-Locked keyword for ultimates

Basic actions exempt from mismatch penalty

Phase 2 — Acquisition
Post-boss "Moments of Clarity" choice panels (A.1)

Combat milestone tracking for unlocks (A.2 — Acts II–IV)

Phase 3 — Combat Depth
Rhythm tag system for abilities (Slash/Taunt/Command)

Chaining logic and bonuses (C.1)

Cooldown system with UI display (D.6)

Phase 4 — Set Bonuses
Sovereign set bonus (stack damage reduction)

Ambassador set bonus (Morale contagion)

Executioner set bonus V2 (extra turn, once per round)

Mixed stance bonuses

Phase 5 — UI Integration
War Table panel inside Memoir scene

Drag-and-drop ability equipping

Set bonus live preview

No warning text

Back button only navigation

Phase 6 — Playtesting & Balance
Test cooldown timers (adjust 2/3/4/once as needed)

Test Executioner set bonus V2 for power level

Test mismatch penalty clarity (players learn by doing)

Test War Table flow speed

Part 9: Player Experience Summary
Phase	Traditional RPG	This Design	Player Feeling
Acquisition	Level-up menu	Post-boss narrative choices + combat milestones	"I chose this. I earned this."
Equipping	Spreadsheet screen	War Table in Memoir (themed, no warnings)	"Every decision matters."
Combat	Scroll, click, wait	Chaining + mismatch tension + set bonuses	"I am in control. This is a dance."
Mastery	Numbers go up	Rhythm chains + set bonus optimization	"I understand her now."
End of Document

All approved ideas are ready for implementation. No code has been written — this is a design specification only.


