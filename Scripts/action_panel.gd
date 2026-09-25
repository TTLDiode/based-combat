class_name ActionPanel
extends Control

signal basic_pressed()
signal ability_pressed(slot: int)  # slot 0–3

@onready var _btn_basic: Button      = $Panel/VBoxContainer/BasicContainer/BasicAction
@onready var _btn1:      Button      = $Panel/VBoxContainer/AbilityContainer1/Action1
@onready var _btn2:      Button      = $Panel/VBoxContainer/AbilityContainer2/Action2
@onready var _cur_basic: TextureRect = $Panel/VBoxContainer/BasicContainer/TextureRect
@onready var _cur1:      TextureRect = $Panel/VBoxContainer/AbilityContainer1/TextureRect
@onready var _cur2:      TextureRect = $Panel/VBoxContainer/AbilityContainer2/TextureRect

@onready var _con1: Control = $Panel/VBoxContainer/AbilityContainer1
@onready var _con2: Control = $Panel/VBoxContainer/AbilityContainer2
@onready var _con3: Control = $Panel/VBoxContainer/AbilityContainer3

var _btns: Array[Button]
var _ability_btns: Array[Button]
var _cursors: Array[TextureRect]
var _ability_containers: Array

func _ready() -> void:
	_btns               = [_btn_basic, _btn1, _btn2]
	_ability_btns       = [_btn1, _btn2]
	_cursors            = [_cur_basic, _cur1, _cur2]
	_ability_containers = [_con1, _con2, _con3]

	for cursor in _cursors:
		cursor.hide()

	# The menu cursor is driven by BattleMenu's phase machine, not by Godot's
	# focus system — focus would let arrow keys wander between panels and would
	# make a focused Button swallow Enter.
	for btn in _btns:
		btn.focus_mode = Control.FOCUS_NONE

	_btn_basic.pressed.connect(func(): basic_pressed.emit())
	for i in range(1, _btns.size()):
		var idx := i - 1
		_btns[i].pressed.connect(func(): ability_pressed.emit(idx))

# Returns the button at the given slot (0 = basic, 1–3 = abilities).
func get_btn(slot: int) -> Button:
	return _btns[slot] if slot < _btns.size() else null

# Shows the cursor beside one slot; pass -1 to hide all.
func show_cursor(idx: int) -> void:
	for i in range(_cursors.size()):
		_cursors[i].visible = (i == idx)

# Called once at battle start.
func setup(equipped: Array) -> void:
	for i in range(_ability_btns.size()):
		var ab: Dictionary = equipped[i] if i < equipped.size() else {}
		if ab.is_empty():
			_ability_btns[i].text     = "— Empty —"
			_ability_btns[i].disabled = true
		else:
			_ability_btns[i].text     = ab.get("name", "Ability %d" % (i + 1))
			_ability_btns[i].disabled = false

# Called each turn start.
# states: Array of Dictionaries, one per slot:
#   { "label": String, "disabled": bool }
func refresh(states: Array) -> void:
	for i in range(_ability_btns.size()):
		if i >= states.size():
			break
		_ability_btns[i].text     = states[i].get("label", "?")
		_ability_btns[i].disabled = states[i].get("disabled", false)

# slot: 0–2 matching ab1–ab3
func set_slot_visible(slot: int, is_visible: bool) -> void:
	if slot < _ability_containers.size():
		_ability_containers[slot].visible = is_visible

# item: 0 = basic (always shown), 1–2 = ability slots.
func is_slot_visible(item: int) -> bool:
	if item == 0:
		return true
	var container_idx := item - 1
	if container_idx >= _ability_containers.size():
		return false
	return _ability_containers[container_idx].visible
