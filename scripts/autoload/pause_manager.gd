# Titre: PauseManager
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI

extends Node

signal pause_changed(is_paused: bool)

# Détermine pourquoi le jeu est en pause.
# Si une ou plusieurs raisons sont validées, le jeu se mets en pause.
var _reasons: Dictionary = {} # raison -> true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func request_pause(reason: StringName) -> void:
	_reasons[reason] = true
	_apply()


func release_pause(reason: StringName) -> void:
	_reasons.erase(reason)
	_apply()


func is_paused() -> bool:
	return not _reasons.is_empty()


func has_reason(reason: StringName) -> bool:
	return _reasons.has(reason)


# À appeler avant de changer de scène pour ne jamais rester bloqué en pause.
func clear() -> void:
	_reasons.clear()
	_apply()


func _apply() -> void:
	var should_pause := not _reasons.is_empty()
	if get_tree().paused != should_pause:
		get_tree().paused = should_pause
		pause_changed.emit(should_pause)
