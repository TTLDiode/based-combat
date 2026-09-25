class_name Princess
extends Node2D

signal attack_finished
signal hit_landed

@onready var anim:    AnimationPlayer = $CharacterBody2D/Sprite2D/AnimationPlayer
@onready var _sprite: Sprite2D        = $CharacterBody2D/Sprite2D

func _ready() -> void:
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("idle")

func playAnimation(animation: String) -> void:
	anim.play(animation)

func _trigger_hit() -> void:
	hit_landed.emit()

func flash_hit() -> void:
	var tw := create_tween().set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "self_modulate", Color(2.0, 0.3, 0.3), 0.05)
	tw.tween_property(_sprite, "self_modulate", Color.WHITE, 0.3)

func _on_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		"entrance":
			anim.play("idle")
		"attack":
			anim.play("idle")
			attack_finished.emit()
