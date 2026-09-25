class_name EnemyGroup
extends Node2D

const MAX_ENEMIES := 3

func _ready() -> void:
	var count := get_enemies().size()
	if count > MAX_ENEMIES:
		push_warning("EnemyGroup: %d enemies found — only the first %d will be used." % [count, MAX_ENEMIES])

func get_enemies() -> Array[EnemyController]:
	var result: Array[EnemyController] = []
	for child in get_children():
		if child is EnemyController:
			result.append(child)
			if result.size() >= MAX_ENEMIES:
				break
	return result
