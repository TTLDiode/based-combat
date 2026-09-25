# UI Asset Specification

Base viewport: **1280 × 720 px**
Panel occupies the bottom 45% of the screen → **1280 × 324 px**

Canvas filter is set to **nearest-neighbor** (no anti-aliasing), so pixel art works well.

---

## Currently Wired — Drop-in Ready

These are `@export` slots that exist in the scenes right now. Just assign in the Inspector.

### Panel Background
| File | Dimensions | Node | Notes |
|---|---|---|---|
| `Assets/panelbg.png` | **1280 × 324 px** | `CombatPanel/PanelBg` (TextureRect) | Renders on top of the GlassPanel background color. Leave transparent/dark areas where you want the tinted glass to show through — the code-driven background beneath it handles the base color. Works best as a decorative border frame or cathedral arch silhouette. |

### Princess Portrait
| File | Dimensions | Node | Notes |
|---|---|---|---|
| `Assets/princess.png` | **64 × 64 px** | `CombatPanel/PanelContainer/RowTop/PrincessBlock/Portrait` | Displayed at exactly 64×64. Use `princess_portrait` export slot on CombatPanel. |

### Stance Icons
Displayed at **18 × 18 px** inside each StancePill. Assign via the `StanceQueue` export slots.

| File | Slot | Subject |
|---|---|---|
| `Assets/sovereign_icon.png` | `sovereign_icon` | Crown, shield, or regal symbol |
| `Assets/ambassador_icon.png` | `ambassador_icon` | Dove, scroll, or tongue/coin |
| `Assets/executioner_icon.png` | `executioner_icon` | Axe, skull, or blade |

**Recommended asset size:** 32 × 32 px (displayed at 18×18 with aspect-fit, so make the icon fill the canvas with no padding).

### Action Button Icons
Each ActionButton has an `icon_texture` export slot. The display area is **~80 × 16 px** (full button width minus margins, 16px tall).

**Recommended asset size:** 24 × 24 px. The TextureRect uses keep-aspect stretch, so it'll letterbox to 16 × 16 px centered.

| File | Button | Stance |
|---|---|---|
| `Assets/icon_brace.png` | ActionBasic | Sovereign primary |
| `Assets/icon_strike.png` | ActionBasic | Executioner primary |
| `Assets/icon_unsettle.png` | ActionBasic | Ambassador primary |
| `Assets/icon_iron_crown.png` | ActionAbility1 | Sovereign |
| `Assets/icon_royal_aegis.png` | ActionAbility2 | Sovereign |
| `Assets/icon_silver_tongue.png` | ActionAbility1 | Ambassador |
| `Assets/icon_fracture.png` | ActionAbility2 | Ambassador |
| `Assets/icon_first_blood.png` | ActionAbility1 | Executioner |
| `Assets/icon_clean_cut.png` | ActionAbility2 | Executioner |

> The icon shown updates when the stance changes — ActionBasic will show the Brace icon when Sovereign is primary, Strike when Executioner is primary, etc. You'll need a small code change to swap icon_texture at runtime (currently `_refresh_stance_display()` only updates the name label, not the icon). Low priority.

---

## Audio

Referenced in `Scripts/title_screen.gd`. Place in `Assets/sounds/`.

| File | Usage | Notes |
|---|---|---|
| `Assets/sounds/button_hover.mp3` | Mouse enters any button on title screen | Short, soft tone — 0.2–0.5s |
| `Assets/sounds/button_click.mp3` | Button press on title screen | Crisp click — 0.1–0.2s |

---

## Needs Code Changes to Support (Future)

These would require adding a TextureRect node or export var before the asset can be used.

### Enemy Portraits
No portrait slot exists in EnemyCard yet. To add one:
- Add `@export var portrait: Texture2D` to `Resources/EnemyData.gd`
- Add a `TextureRect` as the first child of `EnemyCard/VBox` (recommended: **48 × 48 px**, displayed at that size)
- Wire it in `EnemyCard.setup()`

Suggested file convention: `Resources/Enemies/portrait_guard.png`, `portrait_knight.png`, etc.

### Crest Segment Shape
Currently 5× `ColorRect` nodes (16 × 12 px each, gold). To replace with a custom gem/crystal shape:
- Change each `ColorRect` to a `TextureRect` in the scene
- Supply one shared texture, tinted by code via `modulate`
- Recommended size: **16 × 12 px** (exact display size, pixel-perfect)

### HP / Morale Bar Textures
Currently plain `StyleBoxFlat`. To use custom bar textures:
- Add `StyleBoxTexture` overrides instead of `StyleBoxFlat` in `_apply_glass_theme()`
- Needs a 9-slice or tiling texture for fill and background

---

## Layout Reference

At 1280 × 720 with the current anchors:

```
┌──────────────────────────────────────────────────────────┐  ← 0px (top of screen)
│                                                          │
│                     Game World                           │
│                                                          │
├──────────────────────────────────────────────────────────┤  ← 396px (anchor_top = 0.55)
│  Portrait │       Stance Pills        │  Z  │  X  │  C  │  ← RowTop (~120px)
│  HP Bar   │  [Primary] [Secondary]    │     │     │     │
│  ◆◆◆◆◆   │  Authority [A]            │     │     │     │
├──────────────────────────────────────────────────────────┤  ← ~516px
│  Guard: "Who's there—"                                   │  ← DialogueBar (34px)
├──────────────────────────────────────────────────────────┤  ← ~550px
│  [Enemy Card]  [Enemy Card]  [Enemy Card]  │  Tooltip   │  ← RowBottom (~170px)
└──────────────────────────────────────────────────────────┘  ← 720px
```

Enemy Card internal layout (130 × 80 px minimum):
```
[ Name Label ──────────── GRUNT ]   ← ~16px
[ ██████████████ HP Bar         ]   ← 8px
[ ████████ Morale Bar           ]   ← 6px
[ Intent: "Lunges at you ~12dmg"]   ← ~16px (autowrap)
```
