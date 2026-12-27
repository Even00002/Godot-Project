extends Node2D


func _ready() -> void:
	$Blood.emitting = true
	$SFX.play()


func _on_blood_finished() -> void:
	queue_free()
