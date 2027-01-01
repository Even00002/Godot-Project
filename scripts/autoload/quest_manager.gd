# Titre: Quest Manager
# Auteur: ClaudeAI

extends Node

signal offers_changed(faction: StringName)
signal quest_completed(quest: QuestData)
signal active_quests_changed()
signal quest_progress_changed(quest_id: String, current: int, target: int)

var offers: Dictionary = {}
var accepted: Dictionary = {}
var progress: Dictionary = {}
var custom_match: Dictionary = {}


func _ready() -> void:
	load_data(Profile.quest_data)
	for faction in [&"wandering_mage", &"inquisitor"]:
		if not offers.has(faction):
			_refresh_offers(faction)


func load_data(data: Dictionary) -> void:
	offers = data.get("offers", {})
	accepted = data.get("accepted", {})
	progress = data.get("progress", {})
	custom_match = data.get("custom_match", {})


func save_data() -> void:
	Profile.quest_data = {
		"offers": offers,
		"accepted": accepted,
		"progress": progress,
		"custom_match": custom_match,
	}
	Profile.save()


func get_offers(faction: StringName) -> Array:
	return offers.get(faction, []) as Array


func get_active_quests() -> Array:
	var result: Array = []
	for faction in accepted:
		var quest_id := String(accepted[faction])
		var quest := _find_quest(quest_id)
		if quest != null:
			result.append({
				"id": quest_id,
				"faction": faction,
				"quest": quest,
				"progress": int(progress.get(quest_id, 0)),
			})
	return result


func accept(faction: StringName, quest_id: String) -> bool:
	if accepted.has(faction) or not _offer_has(faction, quest_id):
		return false
	accepted[faction] = quest_id
	progress[quest_id] = 0
	save_data()
	active_quests_changed.emit()
	return true


func record_wave_survived(waves: int) -> void:
	for quest_id in accepted.values():
		var quest := _find_quest(String(quest_id))
		if quest == null:
			continue
		if quest.quest_type == QuestData.Type.SURVIVE_WAVES:
			progress[quest_id] = waves
		elif quest.quest_type == QuestData.Type.SURVIVE_CUSTOM and custom_match.get(quest_id, false):
			progress[quest_id] = waves
		else:
			continue
		quest_progress_changed.emit(String(quest_id), int(progress[quest_id]), quest.target_count)
		_try_complete(String(quest_id), quest)


func record_enemy_kill(enemy_name: String) -> void:
	for quest_id in accepted.values():
		var quest := _find_quest(String(quest_id))
		if quest != null and quest.quest_type == QuestData.Type.KILL_ENEMY and quest.enemy_name == enemy_name:
			progress[quest_id] = int(progress.get(quest_id, 0)) + 1
			quest_progress_changed.emit(String(quest_id), int(progress[quest_id]), quest.target_count)
			_try_complete(String(quest_id), quest)


func record_custom(property: StringName, value: float) -> void:
	for quest_id in accepted.values():
		var quest := _find_quest(String(quest_id))
		if quest != null and quest.quest_type == QuestData.Type.SURVIVE_CUSTOM and quest.custom_property == property:
			custom_match[quest_id] = is_equal_approx(value, quest.custom_value)


func _try_complete(quest_id: String, quest: QuestData) -> void:
	if int(progress.get(quest_id, 0)) < quest.target_count:
		save_data()
		return
	accepted.erase(quest.faction)
	progress.erase(quest_id)
	custom_match.erase(quest_id)
	Profile.standing[quest.faction] = int(Profile.standing.get(quest.faction, 0)) + quest.reward_standing
	Profile.coins += quest.reward_coins
	if not String(quest.reward_cosmetic).is_empty():
		Profile.owned.append(String(quest.reward_cosmetic))
	quest_completed.emit(quest)
	active_quests_changed.emit()
	_refresh_offers(quest.faction)
	save_data()


func _refresh_offers(faction: StringName) -> void:
	var result: Array = []
	for i in 3:
		result.append(_make_quest(faction, i))
	offers[faction] = result
	offers_changed.emit(faction)
	save_data()


func _make_quest(faction: StringName, index: int) -> Dictionary:
	var type = QuestData.Type.values().pick_random()
	var quest := QuestData.new()
	quest.faction = faction
	quest.quest_type = type
	quest.target_count = randi_range(2, 10)
	quest.title = "Quest %d" % (index + 1)
	if type == QuestData.Type.SURVIVE_WAVES:
		quest.description = "Survive %d waves." % quest.target_count
	elif type == QuestData.Type.SURVIVE_CUSTOM:
		quest.custom_property = &"enemyAmountMultiplier"
		quest.custom_value = 2.0
		quest.description = "Survive %d waves with enemy amount x2." % quest.target_count
	else:
		quest.enemy_name = ["Walker", "Runner", "Spitter"].pick_random()
		quest.target_count = randi_range(5, 15)
		quest.description = "Kill %d %s enemies." % [quest.target_count, quest.enemy_name]
	_set_quest_rewards(quest)
	return {"id": "%s_%d_%d" % [faction, index, Time.get_ticks_msec()], "data": quest}


func _set_quest_rewards(quest: QuestData) -> void:
	var difficulty := float(quest.target_count)
	if quest.quest_type == QuestData.Type.SURVIVE_CUSTOM:
		difficulty *= 2.5
	elif quest.quest_type == QuestData.Type.KILL_ENEMY:
		difficulty *= 0.55
	var normalized := clampf(difficulty / 25.0, 0.0, 1.0)
	quest.reward_coins = roundi(5.0 + 75.0 * normalized)
	quest.reward_standing = roundi(2.0 + 18.0 * normalized)


func _offer_has(faction: StringName, quest_id: String) -> bool:
	for entry in get_offers(faction):
		if entry.id == quest_id:
			return true
	return false


func _find_quest(quest_id: String) -> QuestData:
	for faction in offers:
		for entry in get_offers(faction):
			if entry.id == quest_id:
				return entry.data
	return null
