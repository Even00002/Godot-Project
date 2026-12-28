# Titre: Cosmétique
# Auteur: ClaudeAI

## Un .tres par cosmétique dans res://resources/cosmetics/ : il est détecté automatiquement.
class_name Cosmetic
extends Resource

enum Slot { HAT, HAIRS, EYES, AURA, SKIN }
enum Rarity { COMMON, RARE, EPIC }

@export var id: StringName ## Unique, saved in the player profile: never rename it.
@export var displayName: String
@export var slot: Slot
@export var rarity: Rarity
@export var texture: Texture2D
@export var unlockedByDefault: bool = false
