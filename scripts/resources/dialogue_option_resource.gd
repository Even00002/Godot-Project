# Titre: Option de dialogue
# Auteur: ClaudeAI

class_name DialogueOption
extends Resource

@export var text: String
@export var next_dialogue: Dialogue
@export var exit_dialogue: bool = false
