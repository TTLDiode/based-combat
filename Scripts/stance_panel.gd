class_name StancePanel
extends Control

signal dialogue_finished

# ── Node refs ────────────────────────────────────────
@onready var stance_queue:     StanceQueue   = $SubPanel/VBoxContainer/StancesRow
@onready var authority_btn:    Button        = $SubPanel/VBoxContainer/AuthorityBtn
@onready var authority_sub:    VBoxContainer = $SubPanel/VBoxContainer/AuthoritySubmenu
@onready var _dialogue_panel:  Panel         = $SubPanel/VBoxContainer/SpeechPanel
@onready var _portrait:        TextureRect   = $SubPanel/VBoxContainer/SpeechPanel/HBoxContainer/CharPortrait
@onready var _speaker_label:   Label         = $SubPanel/VBoxContainer/SpeechPanel/HBoxContainer/DialoguePanel/SpeakerLabel
@onready var _text_label:      Label         = $SubPanel/VBoxContainer/SpeechPanel/HBoxContainer/DialoguePanel/DialogueBox

# ── Dialogue state ────────────────────────────────────
var _dialogue_active: bool = false
var _is_typing:       bool = false
var _skip_typing:     bool = false
var _advance:         bool = false

func _ready() -> void:
	_dialogue_panel.hide()

func _unhandled_key_input(event: InputEvent) -> void:
	if not _dialogue_active:
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
		if _is_typing:
			_skip_typing = true
		else:
			_advance = true

# ── Public API ────────────────────────────────────────

# Show a sequence of dialogue lines and await completion.
# Each dict: { "text": String, "speaker": String, "portrait": Texture2D (optional) }
# Caller should disable player input before calling this.
func begin_dialogue(lines: Array) -> void:
	_dialogue_active = true
	_dialogue_panel.show()
	for line in lines:
		await _show_line(line.get("text", ""), line.get("portrait", null), line.get("speaker", ""))
	_dialogue_panel.hide()
	_dialogue_active = false
	dialogue_finished.emit()

func dismiss_dialogue() -> void:
	_dialogue_panel.hide()
	_dialogue_active = false
	_advance = true  # unblocks any pending await in _show_line

# ── Internal ──────────────────────────────────────────

func _show_line(text: String, portrait: Texture2D = null, speaker: String = "") -> void:
	_portrait.texture    = portrait
	_portrait.visible    = portrait != null
	_speaker_label.text  = speaker
	_speaker_label.visible = speaker != ""
	_text_label.text     = ""
	_skip_typing       = false
	_advance           = false

	# Typewriter
	_is_typing = true
	for i in text.length():
		if _skip_typing:
			_text_label.text = text
			break
		_text_label.text = text.substr(0, i + 1)
		await get_tree().create_timer(0.03).timeout
	_is_typing = false

	while not _advance:
		await get_tree().process_frame
