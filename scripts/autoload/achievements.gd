# Titre: Achievements
# Auteur: ClaudeAI

extends Node

const PATH := "user://achievements.cfg"
const FOLDER := "res://resources/achievements/"

signal achievement_unlocked(achievement: Achievement)

var catalog: Dictionary = {}
var stats: Dictionary = {}
var unlocked: Dictionary = {}
var return_to_shop := false


func _ready() -> void:
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".tres"):
			var achievement := load(FOLDER + file) as Achievement
			if achievement != null and not String(achievement.id).is_empty():
				catalog[String(achievement.id)] = achievement
	_load()
	_check_all()


func increment_stat(stat: StringName, amount: int = 1) -> void:
	set_stat(stat, int(stats.get(stat, 0)) + amount)


func set_stat(stat: StringName, value: int) -> void:
	var key := String(stat)
	stats[key] = maxi(int(stats.get(key, 0)), value)
	_check_all()
	save()


func unlock(id: StringName) -> bool:
	var key := String(id)
	if unlocked.has(key) or not catalog.has(key):
		return false
	unlocked[key] = Time.get_unix_time_from_system()
	save()
	achievement_unlocked.emit(catalog[key])
	return true


func is_unlocked(id: StringName) -> bool:
	return unlocked.has(String(id))


func trigger(trigger_id: StringName) -> void:
	for achievement_id in catalog:
		var achievement: Achievement = catalog[achievement_id]
		if achievement.trigger == trigger_id and not is_unlocked(achievement.id):
			unlock(achievement.id)


func trigger_upgrade(upgrade: Upgrade, taken_upgrades: Dictionary = {}) -> void:
	if upgrade == null:
		return
	var resource_id := upgrade.resource_path.get_file().get_basename()
	resource_id = resource_id.trim_suffix("_upgrade")
	trigger(StringName("upgrade_" + resource_id))
	trigger(StringName("upgrade_" + upgrade.upgradeName.to_snake_case()))
	if "perk" in upgrade:
		trigger(StringName("upgrade_" + String(upgrade.perk)))
	for achievement_id in catalog:
		var achievement: Achievement = catalog[achievement_id]
		if achievement.trigger_upgrade_id != &"" and achievement.trigger_upgrade_count > 0:
			if _upgrade_matches(upgrade, achievement.trigger_upgrade_id) and int(taken_upgrades.get(upgrade, 0)) >= achievement.trigger_upgrade_count:
				unlock(achievement.id)
		if achievement.trigger_distinct_count > 0 and not achievement.trigger_distinct_upgrade_ids.is_empty():
			var distinct := 0
			for taken in taken_upgrades:
				if int(taken_upgrades[taken]) <= 0:
					continue
				for id in achievement.trigger_distinct_upgrade_ids:
					if _upgrade_matches(taken, id):
						distinct += 1
						break
			var met := distinct == achievement.trigger_distinct_count if achievement.trigger_distinct_exact else distinct >= achievement.trigger_distinct_count
			if met:
				unlock(achievement.id)


func _upgrade_matches(upgrade: Upgrade, id: StringName) -> bool:
	if upgrade == null:
		return false
	var resource_id := upgrade.resource_path.get_file().get_basename().trim_suffix("_upgrade")
	if StringName(resource_id) == id or StringName(upgrade.upgradeName.to_snake_case()) == id:
		return true
	if "perk" in upgrade:
		return StringName(upgrade.perk) == id
	return false


func progress(achievement: Achievement) -> float:
	if achievement == null or achievement.target <= 0:
		return 0.0
	if not achievement.trigger.is_empty():
		return 1.0 if is_unlocked(achievement.id) else 0.0
	return clampf(float(stats.get(String(achievement.stat), 0)) / float(achievement.target), 0.0, 1.0)


func save() -> void:
	if Profile.active_slot >= 0:
		Profile.save_slot(Profile.active_slot)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("achievements", "stats", stats)
	cfg.set_value("achievements", "unlocked", unlocked)
	cfg.save(PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	stats = cfg.get_value("achievements", "stats", stats)
	unlocked = cfg.get_value("achievements", "unlocked", unlocked)


func _check_all() -> void:
	for achievement_id in catalog:
		var achievement: Achievement = catalog[achievement_id]
		if not is_unlocked(achievement.id) and int(stats.get(String(achievement.stat), 0)) >= achievement.target:
			unlock(achievement.id)
