# Titre: Ressource Upgrade
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Upgrade
extends Resource

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, UNIQUE }

@export var upgradeName: String ## The upgrade's name.
@export_multiline var upgradeDescription: String ## What the upgrade does.
@export var upgradeRarity: Rarity = Rarity.COMMON ## Used later to weight the random draw.
@export var upgradeIcon: Texture ## Optional icon.
