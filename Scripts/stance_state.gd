class_name StanceState
extends RefCounted

# The stance model — the Primary/Secondary pair that drives all basic-action
# combos. Pure data, no scene-tree dependency. The StanceQueue widget renders
# from the changed signal; it never stores stance state itself.

signal changed(primary: String, secondary: String)

const STANCES = ["sovereign", "ambassador", "executioner"]

var _queue: Array[String] = ["sovereign", "ambassador"]

func randomize_start() -> void:
	_queue[0] = STANCES[randi() % 3]
	_queue[1] = _pick_except(_queue[0])
	_emit()

func cycle() -> void:
	_queue[0] = _queue[1]                   # secondary becomes primary
	_queue[1] = _pick_except(_queue[0])     # roll new secondary — can't equal new primary
	_emit()

func swap_secondary() -> void:
	var other = STANCES.filter(func(s): return s != _queue[0] and s != _queue[1])
	if other.size() > 0:
		_queue[1] = other[0]
	_emit()

func force_primary(stance: String) -> void:
	_queue[0] = stance
	if _queue[1] == stance:
		_queue[1] = _pick_except(stance)
	_emit()

func set_stances(primary: String, secondary: String) -> void:
	_queue[0] = primary
	_queue[1] = secondary
	_emit()

func get_primary() -> String:
	return _queue[0]

func get_secondary() -> String:
	return _queue[1]

# ── Internal ────────────────────────────────────────
func _pick_except(excluded: String) -> String:
	var choices = STANCES.filter(func(s): return s != excluded)
	return choices[randi() % choices.size()]

func _emit() -> void:
	changed.emit(_queue[0], _queue[1])
