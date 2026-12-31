# Titre: Bannière de vague
# Auteur: ClaudeAI
# Description: Euh... Claude? Tu fais des sidequests ou bien?

extends CanvasLayer

@onready var _label: Label = $Label
var _tween: Tween


func _ready() -> void:
	layer = 3
	_label.modulate.a = 0.0


func announce(text: String) -> void:
	_label.text = text
	if _tween:
		_tween.kill()
	_label.modulate.a = 1.0
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_interval(1.2)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.4)
