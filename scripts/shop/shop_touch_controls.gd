# Titre: Controles tactiles du shop
# Auteur: ClaudeAI

extends Control

var player: Node2D
var _stick_index := -1
var _stick_center := Vector2.ZERO
var _stick_offset := Vector2.ZERO
var _interact_index := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _draw() -> void:
	draw_circle(_stick_center, 70.0, Color(0, 0, 0, 0.25))
	draw_circle(_stick_center + _stick_offset, 32.0, Color(1, 1, 1, 0.45))
	var interact_center := Vector2(size.x - 100.0, size.y - 100.0)
	draw_circle(interact_center, 48.0, Color(1, 1, 1, 0.35))
	draw_string(get_theme_default_font(), interact_center - Vector2(20, -5), "USE", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 18)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < size.x * 0.5:
			_stick_index = event.index
			_stick_center = event.position
		elif event.pressed and event.position.x > size.x * 0.5:
			_interact_index = event.index
			player.touch_interact = true
		if not event.pressed and event.index == _stick_index:
			_stick_index = -1
			_stick_offset = Vector2.ZERO
			player.touch_move = Vector2.ZERO
		if not event.pressed and event.index == _interact_index:
			_interact_index = -1
	elif event is InputEventScreenDrag and event.index == _stick_index:
		_stick_offset = event.position - _stick_center
		if _stick_offset.length() > 60.0:
			_stick_offset = _stick_offset.normalized() * 60.0
		player.touch_move = _stick_offset / 60.0
	queue_redraw()
