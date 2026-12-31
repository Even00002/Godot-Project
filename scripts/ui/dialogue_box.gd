# Titre: Boite de dialogue
# Auteur: ClaudeAI

extends CanvasLayer

signal finished

const REASON := &"dialogue"

var dialogue: Dialogue
var speaker_name := ""
var portrait_texture: Texture2D
var _index := 0

@onready var speaker_label: Label = $Panel/Margin/Column/Speaker
@onready var text_label: RichTextLabel = $Panel/Margin/Column/Text
@onready var portrait: TextureRect = $Panel/Margin/Column/Portrait
@onready var options_container: VBoxContainer = $Panel/Margin/Column/Options


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PauseManager.request_pause(REASON)
	_show_current()


func _unhandled_input(event: InputEvent) -> void:
	if not options_container.get_children().is_empty():
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		advance()


func advance() -> void:
	_index += 1
	if _index >= dialogue.lines.size():
		PauseManager.release_pause(REASON)
		finished.emit()
		queue_free()
		return
	_show_current()


func _show_current() -> void:
	for child in options_container.get_children():
		child.queue_free()
	var line: DialogueLine = dialogue.lines[_index]
	speaker_label.text = speaker_name if not speaker_name.is_empty() else line.speaker
	text_label.text = line.text
	portrait.texture = portrait_texture
	portrait.visible = portrait_texture != null
	if not line.options.is_empty():
		for option in line.options:
			var button := TextTextureButton.new()
			button.text = option.text
			button.pressed.connect(_choose_option.bind(option))
			options_container.add_child(button)


func _choose_option(option: DialogueOption) -> void:
	if option.exit_dialogue or option.next_dialogue == null:
		PauseManager.release_pause(REASON)
		finished.emit()
		queue_free()
		return
	dialogue = option.next_dialogue
	_index = 0
	_show_current()
