# Titre: Dialogue Pool
# Auteur: Kayros Steelhand

class_name DialoguePool
extends Resource

@export var dialogues: Array[Dialogue] = []


func get_active_dialogues() -> Array[Dialogue]:
	var result: Array[Dialogue] = []
	for dialogue in dialogues:
		if dialogue != null and SystemDate.is_event_active(dialogue.event_id):
			result.append(dialogue)
	return result
