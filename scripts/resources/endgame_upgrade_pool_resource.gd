# Titre: Endgame Upgrade Pool
# Auteur: ClaudeAI

class_name EndgameUpgradePool
extends Resource

@export var upgrades: Array[EndgameUpgrade] = []


func find(id: String) -> EndgameUpgrade:
	for upgrade in upgrades:
		if upgrade != null and String(upgrade.id) == id:
			return upgrade
	return null
