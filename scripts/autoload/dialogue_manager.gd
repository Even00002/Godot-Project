# Titre: Gestionnaire de dialogues
# Auteur: ClaudeAI

extends Node

const DialogueBox := preload("res://scenes/ui/dialogue_box.tscn")

var active: CanvasLayer
var _closed_at := -1000


func show_dialogue(dialogue: Dialogue, speaker_name: String = "", portrait: Texture2D = null) -> void:
	if active != null or dialogue == null or dialogue.lines.is_empty() or not SystemDate.is_event_active(dialogue.event_id):
		return
	active = DialogueBox.instantiate()
	var personalized := dialogue.duplicate(true)
	for line in personalized.lines:
		line.text = line.text.replace("{player_name}", Profile.player_name)
	active.dialogue = personalized
	active.speaker_name = speaker_name
	active.portrait_texture = portrait
	active.finished.connect(func():
		active = null
		_closed_at = Time.get_ticks_msec()
	)
	get_tree().root.add_child(active)


func is_recently_closed() -> bool:
	return Time.get_ticks_msec() - _closed_at < 350
