# Titre: PauseMenu
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI
extends CanvasLayer

const REASON := &"pause_menu"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Doit continuer à tourner en pause.
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	
	if visible:
		close()
	elif not PauseManager.is_paused(): # Ne s'ouvre pas par-dessus un autre menu (upgrades...).
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	show()
	PauseManager.request_pause(REASON)


func close() -> void:
	hide()
	PauseManager.release_pause(REASON)


func _on_resume_pressed() -> void:
	close()


func _on_back_to_menu_pressed() -> void:
	PauseManager.clear()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
