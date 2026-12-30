# Titre: Ressource de ligne de dialogue
# Auteur: ClaudeAI

class_name DialogueLine
extends Resource

@export var speaker: String
@export_multiline var text: String
@export var options: Array[DialogueOption] = []
