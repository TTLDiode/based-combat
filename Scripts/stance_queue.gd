class_name StanceQueue
extends HBoxContainer

const QUEUE_ORDER = ["sovereign", "ambassador", "executioner"]

var _queue: Array[String] = ["sovereign", "ambassador", "executioner"]

@onready var pill_primary   = $PillPrimary
@onready var pill_secondary = $PillSecondary
@onready var pill_queued    = $PillQueued

func _ready() -> void:
	_refresh_pills()

func cycle() -> void:
	var front = _queue.pop_front()
	_queue.append(front)
	_refresh_pills()

func force_primary(stance: String) -> void:
	# rotate until desired stance is at front
	var attempts = 0
	while _queue[0] != stance and attempts < 3:
		cycle()
		attempts += 1
	_refresh_pills()

func get_primary() -> String:
	return _queue[0]

func get_secondary() -> String:
	return _queue[1]

func _refresh_pills() -> void:
	pill_primary.set_stance(_queue[0],   "primary")
	pill_secondary.set_stance(_queue[1], "secondary")
	pill_queued.set_stance(_queue[2],    "queued")
