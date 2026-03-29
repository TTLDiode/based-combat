# 👑 Princess & The Knight — Game Design Document
> *A high fantasy epic turn-based RPG about a princess who kills.*

---

## 🧭 Overview

| Field | Detail |
|---|---|
| **Genre** | Turn-based RPG |
| **Tone** | High fantasy epic, violent, narrative-driven |
| **Platform** | PC only |
| **Visual Style** | Pixel art + hand-drawn mix, side-scrolling 2D |
| **Scope** | 20+ hours, deep single playthrough |
| **Protagonist** | A princess with a sword |
| **Objective** | Reach The Knight and slay the dragon |
| **Core Narrative Hook** | The game constantly reminds the player the princess kills, murders, and assassinates — this is a major plot point for the finale twist |

---

## ⚔️ Core Combat System — The Stance System

### Philosophy
The princess is not a party of one — she is a **force of one**. Her depth comes from layered systems rather than raw numbers.

### The Three Stances

| Stance | Identity |
|---|---|
| **Sovereign** | Defense, endurance, pressure, punishment |
| **Ambassador** | Manipulation, debuffs, Morale destruction, enemy exploitation |
| **Executioner** | Raw damage, finishers, kill efficiency |

---

### The Queue System (Aphelios-Inspired)

The princess always has **two stances active simultaneously**:
- **Primary** — dominant stance, defines her main actions
- **Secondary** — modifies and adds to Primary's actions

All 3 stances exist in a **fixed rotating queue**:

```
[ Sovereign → Ambassador → Executioner → Sovereign → ... ]
```

When she **cycles**, the queue rotates one step:
- Primary is discarded
- Secondary becomes the new Primary
- The next stance in the queue becomes the new Secondary

**Example walkthrough:**
```
Start:    Primary = Sovereign   | Secondary = Ambassador
Cycle →   Primary = Ambassador  | Secondary = Executioner
Cycle →   Primary = Executioner | Secondary = Sovereign
Cycle →   Primary = Sovereign   | Secondary = Ambassador  ← back to start
```

> **Key tension:** You can never jump freely. Reaching a specific Primary requires planning — cycling costs turns and Crest Gauge. That planning pressure is the core skill expression of the system.

---

### Dual-Stance Combo Identities

Each pair of stances creates a distinct combat identity:

| Primary | Secondary | Identity |
|---|---|---|
| Sovereign | Ambassador | Counter-controller — bait and punish |
| Sovereign | Executioner | Tank with a killing blow |
| Ambassador | Sovereign | Fortress debuffer — slow war of attrition |
| Ambassador | Executioner | Burst assassin — weaken then destroy |
| Executioner | Sovereign | Glass cannon with an escape hatch |
| Executioner | Ambassador | Manipulator — enemy turns become her turns |

---

## 💎 Crest Gauge

- **Fills exclusively from stance cycling** — every cycle adds charge
- **Only function:** spend it to **force a specific stance** into Primary immediately, bypassing the queue order
- **Cost of spending it wrong:** leaves you exposed for 1-2 turns with no resource, stuck cycling naturally again

> The gauge is a **tension dial**, not a power button. It asks: *"How badly do you need that stance right now?"*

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
- They execute it on any target — other enemies, themselves
- After the controlled turn, **the enemy dies** — the psychological break is fatal
- Most powerful against groups — forces enemies to kill each other

> Ambassador stance is the most terrifying stance in the game because of this system.

### Morale Visibility
- **Low Wit:** Morale bar is hidden or shown as a vague shadowed bar
- **High Wit:** Full Morale bar visible with percentage

---

## 📈 Stat System

Every stat changes **how the game is played**, not just raw numbers:

| Stat | Effect |
|---|---|
| **Wit** | Reveals enemy intent in more detail, shows Morale bar progress |
| **Poise** | Reduces penalties from being in an unfavorable dual-stance combo |
| **Fervor** | Reduces the Crest Gauge cost of cycling stances |
| **Resolve** | Compounds buffs the longer you stay in the same Primary stance |

### Philosophical Stat Split
- **Fervor** rewards restless cycling and flexibility
- **Resolve** rewards commitment and patience

These are opposing playstyles baked directly into the stat screen.

---

## 🔄 Combat Flow

### Round Structure

```
ROUND START
  → Enemy Intent is revealed (detail based on player's Wit stat)

PLAYER TURN
  → 1 Main Action (attack)
  → 1 Stance Cycle (optional)
  → 1 Ability use (optional, with costs)

ENEMY TURN
  → Enemies execute their intent
  → Morale shifts resolve
  → Status effects tick

ROUND END
  → Cooldowns tick down
  → Stance locks expire
  → Next round intent revealed
```

### Player Turn Logic
- **Attack** — always available, no cost, reliable floor
- **Cycle** — free but meaningful, changes combo state without spending the turn
- **Ability** — optional but costly, always has a cost attached

> Three lightweight decisions per turn. Deep without being overwhelming.

---

## 😤 Enemy Design Principles

### Morale State Behavior
- **High Morale:** Hits hard, acts confidently, one big telegraphed strike
- **Damaged Morale:** Erratic, more actions, harder to read — more dangerous than fresh
- **Broken Morale:** Controlled by player, then dies

> Letting Morale decay too slowly is risky — a half-broken enemy is the most dangerous enemy.

### Enemy Action Budget

| Enemy Tier | Action Points |
|---|---|
| **Grunt** | 1 AP — one simple attack |
| **Elite** | 2 AP — attack + buff, or attack twice |
| **Boss** | 3–4 AP — complex sequences, phase-dependent |

### Enemy Intent System
- **Low Wit:** Vague symbol — *"Enemy is preparing something"*
- **High Wit:** Full detail — *"Enemy will use Heavy Slash for ~340 damage"*

---

## 🗡️ Ability System

### Ability Slots (Anti-Overpowered Design)
- Each stance holds **2 active ability slots**
- Chosen before battle or at save points
- At level 28 with 6 unlocked abilities in a stance, you still only bring 2 — every unlock is a **dilemma**

### Ability Cost Types

| Cost Type | Description |
|---|---|
| **Crest Gauge** | Drains your cycling resource |
| **HP cost** | Executioner's brutal moves cost her own blood |
| **Stance lock** | Locks her into that stance for 1 turn — cannot cycle out |
| **Cooldown turns** | Strongest abilities usable every 2–3 turns |

### Late Ability Conditions
Late-game abilities (levels 20–28) require **setup conditions** to fire:
- *Undying Throne* — only triggers if she took damage in the last 2 turns
- *Long Live the Queen* — requires Morale to have been damaged by Ambassador this battle
- *Regicide* — requires Sentence to have been applied first

---

## 📋 Stance Ability Trees

### 👑 Sovereign Stance — *Endurance, pressure, punishment*

| Level | Ability | Description |
|---|---|---|
| 2 | **Iron Crown** | Reduce all incoming damage by 20% for 2 turns |
| 5 | **Royal Aegis** | Negate the next attack entirely, store its damage as bonus on your next hit |
| 9 | **Unyielding** | If HP drops below 25%, gain a free Sovereign cycle that costs no Crest |
| 14 | **Sovereign's Decree** | Force all enemies to target her for 1 turn — Morale damage taken is doubled back at them |
| 20 | **Undying Throne** | Once per battle, survive a killing blow with 1 HP and immediately refill Crest Gauge |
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
| 28 | **Long Live the Queen** | Controlled enemies serve for 2 full turns before collapsing instead of 1 |

---

### ⚰️ Executioner Stance — *Raw damage, finishers, kill efficiency*

| Level | Ability | Description |
|---|---|---|
| 2 | **First Blood** | First attack in a battle always crits |
| 5 | **Clean Cut** | Attacks that kill an enemy instantly restore a small portion of Crest Gauge |
| 9 | **Sentence** | Mark a target — next Executioner attack against them deals 40% bonus damage |
| 14 | **Massacre** | If 2+ enemies are killed in the same turn, deal splash damage to remaining enemies |
| 20 | **Headsman's Ritual** | Charge for one turn — next attack ignores all enemy defense stats entirely |
| 28 | **Regicide** | Once per battle, one attack deals damage equal to 30% of the target's maximum HP |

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

**Level range:** 1–30
**Acts:** 4

---

### ACT I — The Kingdom's Edge *(Levels 1–7)*
> She leaves the castle. The world outside is ugly and she begins killing to survive.

- **Teaches:** Basic stance cycling, Crest Gauge, Morale basics
- **Enemies:** Human soldiers, deserters, bandits — low Morale, easy to break
- **Boss: The Captain of the Gate** — first human she has to completely destroy. Tests Sovereign endurance.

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
- **Boss: The High Priest** — two-phase fight. Phase 1 is Morale-immune. Phase 2 collapses entirely.

---

### ACT IV — The Dragon's Ascent *(Levels 24–30)*
> The final stretch to The Knight. The game makes clear she has left a trail of bodies to get here.

- **Teaches:** Everything — final enemies counter individual stances, forcing fluid cycling
- **Enemies:** Dragon spawn, elite soldiers, corrupted versions of enemy types from all prior acts
- **Boss 1: The Knight** *(the twist)* — full mirror fight, he uses the same stance system she does
- **Final Boss: The Dragon** — multi-phase, each phase targets a different stance. No single strategy survives.

---

### Kill & XP Economy

| Phase | XP Pacing |
|---|---|
| Act I (1–7) | Generous XP — fast early levels to hook the player |
| Act II–III (8–23) | Slows down — requires boss kills and harder enemy types |
| Act IV (24–30) | Brutal — partially locked behind Act IV content, prevents over-grinding the finale |

> Every kill feels like a transaction. She spends lives to become something.

---

## 🖥️ UI Design

### Design Language Rules
- **Color palette:** Deep blacks, dark purples, gold accents for royalty, red for damage. Never bright or cheerful.
- **Typography:** Serif and sharp — royal and ancient, not modern
- **Transitions:** Slow fades or horizontal wipes — never jarring cuts
- **Art split:** Pixel art for sprites and environments, hand-drawn for portraits and key art

---

### ⚔️ Combat UI

**Layout philosophy:** Bottom-heavy. Top 65% is pure battlefield, all UI lives in the bottom 35%.

```
┌─────────────────────────────────────────────┐
│                                             │
│   [PRINCESS SPRITE]        [ENEMY SPRITES]  │  ← 65% battlefield
│                                             │
├─────────────────────────────────────────────┤
│ ♥♥♥♥♥♥  [HP BAR]     [MORALE BARS ENEMIES] │
│ ══════  [CREST GAUGE]                       │
│                                             │
│ [SOVEREIGN|AMBASSADOR]  →  [EXECUTIONER]    │  ← Stance queue display
│                                             │
│  [ ATTACK ]  [ ABILITY 1 ]  [ ABILITY 2 ]  │
│              [ CYCLE ]      [ ITEM ]        │
└─────────────────────────────────────────────┘
```

#### Stance Queue Display
- 3 icons in a row representing current queue
- **Primary:** bright, full color
- **Secondary:** slightly dimmed
- **Third (next):** greyed out
- Cycling triggers a smooth sliding animation left

#### Stance Color Identity
| Stance | Color | Icon |
|---|---|---|
| Sovereign | Gold | Crown |
| Ambassador | Silver | Mask |
| Executioner | Dark red | Axe |

#### Enemy Morale Bars
- Small bars beneath each enemy sprite
- HP = red / Morale = pale blue or white
- Visibility depends on Wit stat

#### Action Buttons
- 2x2 grid, bottom right
- Greyed out when on cooldown or insufficient Crest
- One-line tooltip on hover — no nested menus

---

### 🗺️ Out of Combat UI
- **Minimal HUD** — small HP indicator top left only
- Area title card fades in on zone entry — dark background, elegant typography
- No mini-map (game is linear)

---

### 📋 Menus

#### Pause Menu
Dark semi-transparent overlay, simple vertical list:
```
  RESUME
  ABILITIES
  STATS
  SAVE
  SETTINGS
  QUIT
```

#### Abilities Screen
- Three columns, one per stance, each with their color identity
- Unlocked abilities listed vertically
- Locked abilities shown as greyed silhouettes with level requirement
- 2 active equip slots shown at top of each column
- Tooltip panel on right with full description, cost, and conditions

#### Stats Screen
- Princess portrait on left (hand-drawn)
- Stats listed on right with flavor text:
  - Wit: *"She studies before she strikes"*
  - Resolve: *"She does not waver"*
  - Fervor: *"She moves like the world is ending"*
  - Poise: *"She does not flinch"*
- On level up: allocation screen appears, player distributes points manually

---

### 🎬 Special Screens

#### Title Screen
- Full hand-drawn illustration — princess from behind, facing a distant dark castle or dragon silhouette
- Minimal text: game title, START, SETTINGS, QUIT
- Ambient dark music, no bombast

#### Game Over Screen
- No "YOU DIED" energy
- Single line of narrative text, changes based on where and how she died:
  > *"She never reached him."*
- Portrait fades to black
- Options: **TRY AGAIN** / **MAIN MENU**

#### Save / Checkpoint Screen
- A small journal entry auto-writes itself on save
- One sentence from the princess's perspective summarizing what just happened
- Purely flavor, deeply immersive

#### Victory / Boss Kill Screen
- No loot explosion or score screen
- Still frame — princess standing over the defeated enemy, hand-drawn portrait style
- A brief epitaph for the fallen enemy fades in underneath
- Rewards the player emotionally, not numerically

---

## 📌 Design Pillars Summary

1. **She is a force of one** — depth through layered systems, not party size
2. **Every kill is a transaction** — she spends lives to become something
3. **Planning over reaction** — the stance queue rewards foresight
4. **Tension over power fantasy** — the Crest Gauge is a lifeline, not a win button
5. **The narrative twist earns its ending** — the game's violence is intentional and plot-critical
