# Titre: Ressource de sequence de dialogue
# Auteur: ClaudeAI et Kayros Steelhand

class_name Dialogue
extends Resource

@export var lines: Array[DialogueLine] = []
@export var event_id: StringName = &"" ## Empty means always available.
