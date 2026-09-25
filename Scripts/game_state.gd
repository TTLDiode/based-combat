extends Node

# ── Player Stats ────────────────────────────────────
var wit:     int = 0
var poise:   int = 0
var fervor:  int = 0
var resolve: int = 0

# ── Last fight data for memoir generation ───────────
var last_fight: Dictionary = {
	"damage_dealt":   0.0,
	"damage_taken":   0.0,
	"morale_breaks":  0,
	"authority_uses": 0,
	"turns":          0,
}

# ── Scene-chain data bus ─────────────────────────────
# Set by zone map before changing scene; read by narrative / combat / memoir.
var current_node: Dictionary = {}
# Which node IDs the player can currently click. First node always unlocked.
var unlocked_nodes: Array[String] = ["1-1"]

# ── Progression ─────────────────────────────────────
var current_zone: int = 1

# ── Ability loadout ──────────────────────────────────
# BattleMenu loads the first 3; only 2 slots (X / C) are wired in the UI today.
var equipped_abilities: Array = ["edict_of_delay", "silver_tongue", "the_shortcut", "royal_aegis"]

# ── Fight log ───────────────────────────────────────
func log_fight(data: Dictionary) -> void:
	last_fight = data

# ── Node progression ─────────────────────────────────
# Derives next node ID from current_node["id"] and adds it to unlocked_nodes.
# IDs use "zone-number" format: "1-1", "1-2", …
func unlock_next_node() -> void:
	var id: String = current_node.get("id", "")
	if id.is_empty():
		return
	var parts := id.split("-")
	if parts.size() < 2:
		return
	var next_id := "%s-%d" % [parts[0], int(parts[1]) + 1]
	if next_id not in unlocked_nodes:
		unlocked_nodes.append(next_id)

# ── Stats ────────────────────────────────────────────
func spend_stat_point(stat: String) -> void:
	match stat:
		"wit":     wit     += 1
		"poise":   poise   += 1
		"fervor":  fervor  += 1
		"resolve": resolve += 1

func get_stat(stat: String) -> int:
	match stat:
		"wit":     return wit
		"poise":   return poise
		"fervor":  return fervor
		"resolve": return resolve
	return 0
