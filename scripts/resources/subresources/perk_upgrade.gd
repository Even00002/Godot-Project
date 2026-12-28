# Titre: Upgrade à effet spécial
# Auteur: ClaudeAI

## L'effet est identifié par "perk" et géré par le joueur (voir player.gd).
class_name PerkUpgrade
extends Upgrade

@export var perk: StringName
@export var blockedBy: Array[StringName] ## Not offered once one of these perks is owned.


func _apply_effect(target):
	target.add_perk(perk)
