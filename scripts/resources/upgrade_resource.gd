# Titre: Ressource Upgrade
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Upgrade
extends Resource

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

@export var upgradeName: String ## The upgrade's name.
@export_multiline var upgradeDescription: String ## What the upgrade does.
@export var upgradeRarity: Rarity = Rarity.COMMON ## Used later to weight the random draw.
@export var upgradeIcon: Texture ## Optional icon.
@export var maxStacks: int = 0 ## If the upgrade can be stacked multiple times or not. (0 is unlimited)

@export var upgradeEffects: Array[Modifier] ## The basic effect of the upgrade.
## Leave empty if your effect is determined by a function. Then, write it in a subclass.

func _apply_modifiers(target):
	for effect in upgradeEffects:
		target.add_modif(effect.targetStat, effect.modOperator, effect.modValue)
