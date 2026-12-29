# Titre: Boite de dialogue
# Auteur: ClaudeAI

extends CanvasLayer

signal finished

const REASON := &"dialogue"

var dialogue: Dialogue
var _index := 0

@onready var speaker_label: Label = $Panel/Margin/Column/Speaker
@onready var text_label: RichTextLabel = $Panel/Margin/Column/Text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PauseManager.request_pause(REASON)
	_show_current()


func _unhandled_input(event: InputEvent) -> void:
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
	var line: DialogueLine = dialogue.lines[_index]
	speaker_label.text = line.speaker
	text_label.text = line.text
