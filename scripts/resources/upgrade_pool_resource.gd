# Titre: Upgrade Pool
# Auteur: Majoritairement ClaudeAI, mais basé sur le script de Kayros Steelhand (Louan Baconnier)

class_name UpgradePool
extends Resource

@export var upgrades: Array[Upgrade] ## Every upgrade that can be offered.
## Draw weight per rarity, indexed like Upgrade.Rarity (COMMON, UNCOMMON, RARE, EPIC, UNIQUE).
@export var rarityWeights: Array[float] = [60.0, 25.0, 10.0, 4.0, 1.0]


# taken: Dictionary { Upgrade -> nombre de fois prise }
func roll(count: int, taken: Dictionary, rare_boost: float = 1.0, blocked_tags: Array[StringName] = [], unlocked_tags: Array[StringName] = []) -> Array[Upgrade]:
	var result: Array[Upgrade] = []
	var available := _get_available(taken, blocked_tags, unlocked_tags)
	
	for i in count:
		var by_rarity := _group_by_rarity(available)
		if by_rarity.is_empty():
			break
		var rarity := _pick_rarity(by_rarity, rare_boost)
		var upgrade: Upgrade = by_rarity[rarity].pick_random()
		result.append(upgrade)
		available.erase(upgrade) # Pas de doublon dans ce tirage.
	
	return result


func _get_available(taken: Dictionary, blocked_tags: Array[StringName] = [], unlocked_tags: Array[StringName] = []) -> Array[Upgrade]:
	var list: Array[Upgrade] = []
	for upgrade in upgrades:
		var times: int = taken.get(upgrade, 0)
		var blocked = upgrade is PerkUpgrade and taken.keys().any(func(t): return t is PerkUpgrade and t.perk in upgrade.blockedBy)
		var tag_blocked = upgrade.upgradeTags.any(func(tag): return tag in blocked_tags)
		var tag_locked = upgrade.requiresTags.any(func(tag): return tag not in unlocked_tags)
		if not blocked and not tag_blocked and not tag_locked and (upgrade.maxStacks == 0 or times < upgrade.maxStacks):
			list.append(upgrade)
	return list


func _group_by_rarity(list: Array[Upgrade]) -> Dictionary:
	var groups := {}
	for upgrade in list:
		if not groups.has(upgrade.upgradeRarity):
			groups[upgrade.upgradeRarity] = []
		groups[upgrade.upgradeRarity].append(upgrade)
	return groups


## rare_boost > 1 favorise les raretés élevées.
func _pick_rarity(by_rarity: Dictionary, rare_boost: float) -> int:
	var total := 0.0
	for rarity in by_rarity:
		total += rarityWeights[rarity] * pow(rare_boost, rarity)
	
	var roll := randf() * total
	for rarity in by_rarity:
		roll -= rarityWeights[rarity] * pow(rare_boost, rarity)
		if roll <= 0.0:
			return rarity
	return by_rarity.keys()[0] # Sécurité contre les erreurs d'arrondi.
