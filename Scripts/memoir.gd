class_name Memoir
extends CanvasLayer

@onready var entry_label       = $Center/VBox/EntryLabel
@onready var options_container = $Center/VBox/OptionsContainer
@onready var stat_row          = $Center/VBox/StatRow
@onready var continue_btn      = $Center/VBox/ContinueBtn

var _sfx_click: AudioStreamPlayer

func _ready() -> void:
	layer = 8
	_sfx_click = AudioStreamPlayer.new()
	_sfx_click.stream   = load("res://Assets/sounds/button_click.mp3")
	_sfx_click.volume_db = -10
	add_child(_sfx_click)

	continue_btn.pressed.connect(_on_continue)
	_display(GameState.current_node.get("memoir_entry", ""))

func _on_continue() -> void:
	_sfx_click.play()
	await get_tree().create_timer(0.1).timeout
	GameState.unlock_next_node()
	get_tree().change_scene_to_file("res://Scenes/Zone1/zone_1.tscn")

# ── Display ───────────────────────────────────────────
func _display(entry_text: String) -> void:
	if entry_text == "":
		entry_text = "She writes nothing of it. Some doors simply needed opening."
	entry_label.text = entry_text
	_clear_earnings()

	var earnings := _compute_earnings()
	for e in earnings:
		GameState.spend_stat_point(e["stat"])
		_add_earning_label(e["text"], e["subtext"])

	_refresh_stats()

func _clear_earnings() -> void:
	for child in options_container.get_children():
		child.queue_free()

func _add_earning_label(text: String, subtext: String) -> void:
	var lbl := Label.new()
	lbl.text                 = subtext + "   —   " + text
	lbl.autowrap_mode        = TextServer.AUTOWRAP_WORD
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.65, 0.1, 1.0))
	options_container.add_child(lbl)

func _refresh_stats() -> void:
	stat_row.get_node("WitLabel").text     = "Wit %d"     % GameState.wit
	stat_row.get_node("PoiseLabel").text   = "Poise %d"   % GameState.poise
	stat_row.get_node("FervorLabel").text  = "Fervor %d"  % GameState.fervor
	stat_row.get_node("ResolveLabel").text = "Resolve %d" % GameState.resolve

func _compute_earnings() -> Array[Dictionary]:
	var f   := GameState.last_fight
	var out: Array[Dictionary] = []

	if f.get("morale_breaks", 0) > 0:
		out.append({"stat": "wit",
			"text":    "She read him completely.",
			"subtext": "Wit +1"})

	if f.get("damage_taken", 0.0) > 15.0:
		out.append({"stat": "resolve",
			"text":    "She took the hit and didn't stop.",
			"subtext": "Resolve +1"})

	if f.get("authority_uses", 0) > 0:
		out.append({"stat": "fervor",
			"text":    "She imposed her will on the moment.",
			"subtext": "Fervor +1"})

	if f.get("turns", 0) >= 4:
		out.append({"stat": "poise",
			"text":    "She was patient. Methodical.",
			"subtext": "Poise +1"})

	if f.get("damage_dealt", 0.0) > 25.0:
		out.append({"stat": "fervor",
			"text":    "She was efficient. Lethal.",
			"subtext": "Fervor +1"})

	# Deduplicate — keep first occurrence per stat
	var seen: Array[String] = []
	var deduped: Array[Dictionary] = []
	for e in out:
		if not seen.has(e["stat"]):
			seen.append(e["stat"])
			deduped.append(e)

	if deduped.is_empty():
		deduped.append({"stat": "poise",
			"text":    "She noted everything. Filed it away.",
			"subtext": "Poise +1"})

	return deduped
