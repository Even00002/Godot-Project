# Titre: Presets du mode Custom
# Auteur: ClaudeAI

extends HBoxContainer

signal loaded

static var _last: String = "" ## Survit à la reconstruction du menu après un chargement.

const PATH := "user://presets.cfg"

var mode: GameMode
var properties: Array ## Noms des réglages à sauvegarder.

var _list := OptionButton.new()
var _name := LineEdit.new()


func _ready() -> void:
	_list.item_selected.connect(_load)
	_name.placeholder_text = "Preset name"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_list)
	add_child(_name)
	_name.text = _last
	for entry in [["SAVE", _save], ["DELETE", _delete]]:
		var button := TextTextureButton.new()
		button.text = entry[0]
		button.pressed.connect(entry[1])
		add_child(button)
	_refresh()


func _config() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg


func _refresh() -> void:
	_list.clear()
	_list.add_item("Presets...")
	var cfg := _config()
	for preset in cfg.get_sections():
		_list.add_item(preset)
		if preset == _name.text:
			_list.select(_list.item_count - 1)


func _save() -> void:
	var preset := _name.text.strip_edges().remove_chars("[]\"")
	if preset.is_empty():
		return
	_name.text = preset
	_last = preset
	var cfg := _config()
	for property in properties:
		cfg.set_value(preset, property, mode.get(property))
	for pool in [&"enemyPool", &"bossPool"]:
		cfg.set_value(preset, pool, mode.get(pool).map(func(e): return e.resource_path))
	cfg.save(PATH)
	_refresh()


func _load(index: int) -> void:
	if index == 0:
		return
	var preset := _list.get_item_text(index)
	var cfg := _config()
	for property in properties:
		mode.set(property, cfg.get_value(preset, property, mode.get(property)))
	for pool in [&"enemyPool", &"bossPool"]:
		var enemies: Array[Enemy] = []
		for path in cfg.get_value(preset, pool, []):
			if ResourceLoader.exists(path):
				enemies.append(load(path))
		mode.set(pool, enemies)
	mode.endless_enemyPool = mode.enemyPool.duplicate()
	mode.endless_bossPool = mode.bossPool.duplicate()
	_last = preset
	loaded.emit.call_deferred() # Le menu se reconstruit : pas pendant le signal.


func _delete() -> void:
	var cfg := _config()
	if cfg.has_section(_name.text):
		cfg.erase_section(_name.text)
		cfg.save(PATH)
		_name.clear()
		_last = ""
		_refresh()
