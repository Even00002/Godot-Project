# Titre: Spell Frame
# Auteur: ClaudeAI

extends Control

@onready var _glow: TextureRect = $Glow
@onready var _projectile: TextureRect = $Projectile


func set_spell(spell: Spell) -> void:
	if spell == null:
		return
	_glow.modulate = spell.spellTint
	_projectile.texture = spell.spellProjectile.projectileSprite if spell.spellProjectile != null else null
