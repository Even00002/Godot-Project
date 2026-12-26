# Titre: GameSession
# Auteur: ClaudeAI

## Transporte les choix du menu jusqu'à la scène de jeu.
class_name GameSession
extends RefCounted

static var mode: GameMode ## null si main.tscn est lancée directement.
static var level: PackedScene
