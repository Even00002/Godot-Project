# Titre: PauseMenu
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI
extends CanvasLayer

const REASON := &"pause_menu"
const OptionsScene := preload("res://scenes/ui/options_menu.tscn")
const AbandonAttack := preload("res://scenes/abandon_attack.tscn")

var _options: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Doit continuer à tourner en pause.
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	
	if is_instance_valid(_options):
		_close_options()
	elif visible:
		close()
	elif not PauseManager.is_paused(): # Ne s'ouvre pas par-dessus un autre menu (upgrades...).
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	show()
	PauseManager.request_pause(REASON)


func _on_options_pressed() -> void:
	_options = OptionsScene.instantiate()
	_options.as_overlay = true
	add_child(_options)


func _close_options() -> void:
	if is_instance_valid(_options):
		Settings.save()
		_options.queue_free()
		_options = null


func close() -> void:
	_close_options()
	hide()
	PauseManager.release_pause(REASON)


func _on_resume_pressed() -> void:
	close()


func _on_abandon_pressed() -> void:
	var confirmation := ConfirmationDialog.new()
	confirmation.process_mode = Node.PROCESS_MODE_ALWAYS
	confirmation.dialog_text = "This will end your run. Confirm?"
	confirmation.confirmed.connect(func():
		confirmation.queue_free()
		close()
		var attack = AbandonAttack.instantiate()
		attack.player = get_parent().get_node("PlayerChar")
		get_parent().add_child(attack)
	)
	add_child(confirmation)
	confirmation.popup_centered()


func _on_back_to_menu_pressed() -> void:
	PauseManager.clear()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
