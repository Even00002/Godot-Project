# Titre: Ressource Spell
# Auteur: ClaudeAI

class_name Spell
extends Resource

@export var spellName: String ## The spell name shown in the UI.
@export var spellIcon: Texture2D ## The icon shown for this spell.
@export var spellTint: Color = Color.WHITE ## The spell color tint.
@export var spellProjectile: Projectile ## The projectile cast by this spell.
@export_multiline var spellDescription: String ## Optional description shown by UI.
@export_range(0.1, 5.0, 0.05) var spellCooldownMultiplier: float = 1.0 ## Multiplies the cast cooldown.
@export_range(0.1, 5.0, 0.05) var spellManaCostMultiplier: float = 1.0 ## Multiplies the projectile mana cost.
