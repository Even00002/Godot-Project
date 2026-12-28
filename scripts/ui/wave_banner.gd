# Titre: Bannière de vague
# Auteur: ClaudeAI
# Description: Euh... Claude? Tu fais des sidequests ou bien?

extends CanvasLayer

var _label := Label.new()
var _tween: Tween


func _ready() -> void:
	layer = 3
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 72)
	_label.add_theme_constant_override("outline_size", 12)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.modulate.a = 0.0
	add_child(_label)


func announce(text: String) -> void:
	_label.text = text
	if _tween:
		_tween.kill()
	_label.modulate.a = 1.0
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_interval(1.2)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.4)
