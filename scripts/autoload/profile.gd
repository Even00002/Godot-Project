# Titre: Profile
# Auteur: ClaudeAI

## Argent et cosmétiques, conservés entre les parties.
extends Node

const PATH := "user://profile.cfg"
const FOLDER := "res://resources/cosmetics/"
const BODY := preload("res://assets/textures/cosmetics/body_base.png")
const EYE_SHADER := preload("res://shaders/eye_color.gdshader")
const COINS_PER_WAVE := 10
const SLOT_NODES := ["Hat", "Hairs", "Eyes", "Aura"] ## Même ordre que Cosmetic.Slot.
const SLOT_Z := [4, 3, 2, 0]

## weights : chances par rareté (common, rare, epic). Les auras ne sont que dans la seconde.
const CRATES := [
	{"name": "Basic crate", "price": 50, "weights": [80.0, 20.0, 0.0]},
	{"name": "Epic crate", "price": 150, "weights": [20.0, 50.0, 30.0]},
]

var coins: int = 0
var owned: Array = []
var equipped: Array = ["", "hair_base", "eyes_base", "", ""] ## Un id par Cosmetic.Slot.
var skin: Color = Color.WHITE
var hair_color: Color = Color(0.3, 0.21, 0.0)
var eye_color: Color = Color(0.25, 0.15, 0.05)
var last_reward: int = 0
var catalog: Dictionary = {} ## id -> Cosmetic
var active_slot: int = -1


func _ready() -> void:
	for file in ResourceLoader.list_directory(FOLDER):
		var item := load(FOLDER + file) as Cosmetic
		if item:
			catalog[String(item.id)] = item
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		coins = cfg.get_value("profile", "coins", coins)
		owned = cfg.get_value("profile", "owned", owned)
		equipped = cfg.get_value("profile", "equipped", equipped)
		skin = cfg.get_value("profile", "skin", skin)
		hair_color = cfg.get_value("profile", "hair_color", hair_color)
		eye_color = cfg.get_value("profile", "eye_color", eye_color)
	while equipped.size() < Cosmetic.Slot.size(): # Ancien profil.
		equipped.append("")


func save() -> void:
	if active_slot >= 0:
		save_slot(active_slot)
		return
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "coins", coins)
	cfg.set_value("profile", "owned", owned)
	cfg.set_value("profile", "equipped", equipped)
	cfg.set_value("profile", "skin", skin)
	cfg.set_value("profile", "hair_color", hair_color)
	cfg.set_value("profile", "eye_color", eye_color)
	cfg.save(PATH)


func slot_path(index: int) -> String:
	return "user://save_%d.cfg" % index


func slot_exists(index: int) -> bool:
	return FileAccess.file_exists(slot_path(index))


func list_slots() -> Array[int]:
	var result: Array[int] = []
	for i in 5:
		if slot_exists(i):
			result.append(i)
	return result


func latest_slot() -> int:
	var latest := -1
	var modified := -1.0
	for i in list_slots():
		var time := FileAccess.get_modified_time(slot_path(i))
		if time > modified:
			modified = time
			latest = i
	return latest


func save_slot(index: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "coins", coins)
	cfg.set_value("profile", "owned", owned)
	cfg.set_value("profile", "equipped", equipped)
	cfg.set_value("profile", "skin", skin)
	cfg.set_value("profile", "hair_color", hair_color)
	cfg.set_value("profile", "eye_color", eye_color)
	cfg.set_value("achievements", "stats", Achievements.stats)
	cfg.set_value("achievements", "unlocked", Achievements.unlocked)
	cfg.save(slot_path(index))
	active_slot = index


func load_slot(index: int) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(slot_path(index)) != OK:
		return false
	coins = cfg.get_value("profile", "coins", 0)
	owned = cfg.get_value("profile", "owned", [])
	equipped = cfg.get_value("profile", "equipped", ["", "hair_base", "eyes_base", "", ""])
	skin = cfg.get_value("profile", "skin", Color.WHITE)
	hair_color = cfg.get_value("profile", "hair_color", Color(0.3, 0.21, 0.0))
	eye_color = cfg.get_value("profile", "eye_color", Color(0.25, 0.15, 0.05))
	Achievements.stats = cfg.get_value("achievements", "stats", {})
	Achievements.unlocked = cfg.get_value("achievements", "unlocked", {})
	active_slot = index
	Achievements._check_all()
	while equipped.size() < Cosmetic.Slot.size():
		equipped.append("")
	return true


func create_slot(index: int) -> bool:
	if index < 0 or index >= 5 or slot_exists(index):
		return false
	coins = 0
	owned = []
	equipped = ["", "hair_base", "eyes_base", "", ""]
	skin = Color.WHITE
	hair_color = Color(0.3, 0.21, 0.0)
	eye_color = Color(0.25, 0.15, 0.05)
	Achievements.stats = {}
	Achievements.unlocked = {}
	Achievements._check_all()
	active_slot = index
	save_slot(index)
	return true


func delete_slot(index: int) -> bool:
	if not slot_exists(index):
		return false
	DirAccess.remove_absolute(slot_path(index))
	if active_slot == index:
		active_slot = -1
	return true


func load_latest() -> bool:
	var index := latest_slot()
	return index >= 0 and load_slot(index)


func reward(waves_survived: int) -> void:
	last_reward = maxi(0, waves_survived) * COINS_PER_WAVE
	coins += last_reward
	save()


func owns(id: String) -> bool:
	return catalog.has(id) and (catalog[id].unlockedByDefault or id in owned)


## Objets encore à débloquer dans cette crate (pas de doublons).
func crate_loot(crate: Dictionary) -> Array:
	return catalog.keys().filter(func(id): return not owns(id) and crate.weights[catalog[id].rarity] > 0.0)


## Renvoie le cosmétique obtenu, ou null si l'achat est impossible.
func open_crate(crate: Dictionary) -> Cosmetic:
	var loot := crate_loot(crate)
	if coins < crate.price or loot.is_empty():
		return null
	var total := 0.0
	for id in loot:
		total += crate.weights[catalog[id].rarity]
	var roll := randf() * total
	var picked: String = loot[-1]
	for id in loot:
		roll -= crate.weights[catalog[id].rarity]
		if roll <= 0.0:
			picked = id
			break
	coins -= crate.price
	owned.append(picked)
	save()
	return catalog[picked]


## Applique l'apparence à un noeud "Visual" (joueur ou aperçu).
func apply_to(visual: Node2D) -> void:
	var body := visual.get_node("CharSprite") as Sprite2D
	var skin_id: String = equipped[Cosmetic.Slot.SKIN]
	body.texture = catalog[skin_id].texture if owns(skin_id) else BODY
	body.self_modulate = skin
	for slot in SLOT_NODES.size():
		var id: String = equipped[slot]
		var item: Cosmetic = catalog.get(id) if owns(id) else null
		var node: Node2D = visual.get_node_or_null(SLOT_NODES[slot]) as Node2D
		if item != null and item.sprite_frames != null:
			if not node is AnimatedSprite2D:
				if node != null:
					visual.remove_child(node)
					node.free()
				node = AnimatedSprite2D.new()
				node.name = SLOT_NODES[slot]
				visual.add_child(node)
			var animated := node as AnimatedSprite2D
			animated.sprite_frames = item.sprite_frames
			var animation_names := item.sprite_frames.get_animation_names()
			animated.animation = item.animation_name if item.sprite_frames.has_animation(item.animation_name) else animation_names[0]
			animated.speed_scale = item.animation_speed
			animated.play()
		else:
			if not node is Sprite2D:
				if node != null:
					visual.remove_child(node)
					node.free()
				node = Sprite2D.new()
				node.name = SLOT_NODES[slot]
				visual.add_child(node)
			var sprite := node as Sprite2D
			sprite.texture = item.texture if item != null else null
		node.position = body.position
		node.scale = body.scale
		node.z_index = SLOT_Z[slot]
		if slot == Cosmetic.Slot.HAIRS:
			node.self_modulate = hair_color
		elif slot == Cosmetic.Slot.EYES and node is Sprite2D:
			var material := ShaderMaterial.new()
			material.shader = EYE_SHADER
			material.set_shader_parameter(&"iris_color", eye_color)
			node.material = material
