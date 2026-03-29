extends Node2D

@onready var anim = $CharacterBody2D/Sprite2D/AnimationPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func playAnimation(animation: String):
	anim.play(animation)
	
