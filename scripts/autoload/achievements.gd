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


func progress(achievement: Achievement) -> float:
	if achievement == null or achievement.target <= 0:
		return 0.0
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
