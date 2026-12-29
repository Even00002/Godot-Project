# Titre: Gestionnaire de dialogues
# Auteur: ClaudeAI

extends Node

const DialogueBox := preload("res://scenes/ui/dialogue_box.tscn")

var active: CanvasLayer


func show_dialogue(dialogue: Dialogue) -> void:
	if active != null or dialogue == null or dialogue.lines.is_empty():
		return
	active = DialogueBox.instantiate()
	active.dialogue = dialogue
	active.finished.connect(func(): active = null)
	get_tree().root.add_child(active)
