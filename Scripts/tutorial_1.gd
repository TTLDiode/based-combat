extends Node2D

@onready var Princess = $Princess
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Princess.playAnimation("idle")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
