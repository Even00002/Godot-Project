# Titre: Endgame Upgrade
# Auteur: ClaudeAI

class_name EndgameUpgrade
extends Resource

@export var id: StringName
@export var upgrade_name: String
@export_multiline var description: String
@export var price_ichor: int = 1
@export var source_upgrade: Upgrade
@export var visual_texture: Texture2D
@export var glowmap: Texture2D
@export var lightmap: Texture2D
@export_range(-5, 5) var render_height: int = 0 ## Z index on the player visual.
