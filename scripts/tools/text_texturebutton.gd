@tool
class_name TextTextureButton
extends TextureButton

const NORMAL_TEXTURE := preload("res://assets/textures/ui/buttons/button_normal.png")
const HOVER_TEXTURE := preload("res://assets/textures/ui/buttons/button_hover.png")
const NORMAL_TEXTURE_SMALL := preload("res://assets/textures/ui/buttons/small_normal.png")
const HOVER_TEXTURE_SMALL := preload("res://assets/textures/ui/buttons/small_hover.png")

@export var text: String = "":
	set(value):
		text = value
		if _label:
			_label.text = text

@export var label_settings: LabelSettings:
	set(value):
		label_settings = value
		if _label:
			_label.label_settings = label_settings

@export var text_offset: Vector2 = Vector2.ZERO:
	set(value):
		text_offset = value
		_update_label_layout()


@export var is_small: bool = true:
	set(value):
		is_small = value
		_update_label_layout()

var _label: Label

func _init() -> void:
	texture_normal = NORMAL_TEXTURE
	texture_pressed = HOVER_TEXTURE
	texture_hover = HOVER_TEXTURE
	texture_focused = HOVER_TEXTURE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_label, false, Node.INTERNAL_MODE_FRONT)

func _ready() -> void:
	_label.text = text
	_label.label_settings = label_settings
	_update_label_layout()

func _update_label_layout() -> void:
	if not _label:
		return
	if is_small:
		texture_normal = NORMAL_TEXTURE_SMALL
		texture_pressed = HOVER_TEXTURE_SMALL
		texture_hover = HOVER_TEXTURE_SMALL
		texture_focused = HOVER_TEXTURE_SMALL
	else:
		texture_normal = NORMAL_TEXTURE
		texture_pressed = HOVER_TEXTURE
		texture_hover = HOVER_TEXTURE
		texture_focused = HOVER_TEXTURE
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_left += text_offset.x
	_label.offset_right += text_offset.x
	_label.offset_top += text_offset.y
	_label.offset_bottom += text_offset.y
