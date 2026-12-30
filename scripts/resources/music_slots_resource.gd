# Titre: Ressource des slots musique
# Auteur: ClaudeAI

class_name MusicSlots
extends Resource

@export var calm: AudioStream
@export var normal: AudioStream
@export var intense: AudioStream
@export var shop: AudioStream
@export var game_over: AudioStream
@export_range(1, 30) var intenseEnemyThreshold: int = 7 ## Visible enemies needed to begin intense blending.
@export_range(0.0, 1.0, 0.01) var normalBlendRange: float = 0.35 ## Added visible enemies before normal reaches full.
