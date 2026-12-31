extends Control


## Réglages affichables. "bit" correspond à l'ordre des flags de GameMode.editable.
const SETTINGS := [
	{"bit": 19, "property": &"miniBossChance", "label": "Sub-boss chance per wave", "min": 0, "max": 1, "step": 0.05},
	{"bit": 20, "property": &"miniBossMax", "label": "Max sub-bosses per wave", "min": 0, "max": 5, "step": 1},
	{"bit": 17, "property": &"randomFromPool", "label": "Random enemies from pool"},
	{"bit": 16, "property": &"endless_enable", "label": "Endless mode"},
	{"bit": 5, "property": &"winWave", "label": "Wave amount (-1 = endless)", "min": -1, "max": 300, "step": 1},
	{"bit": 3, "property": &"waveWait", "label": "Time between waves (s)", "min": 1, "max": 60, "step": 0.5},
	{"bit": 14, "property": &"spawnIntervalMultiplier", "label": "Spawn interval (x)", "min": 0.25, "max": 3, "step": 0.25},
	{"bit": 9, "property": &"enemyAmountMultiplier", "label": "Enemy amount (x)", "min": 0.25, "max": 5, "step": 0.25},
	{"bit": 6, "property": &"enemyHealthMultiplier", "label": "Enemy health (x)", "min": 0.25, "max": 5, "step": 0.25},
	{"bit": 7, "property": &"enemySpeedMultiplier", "label": "Enemy speed (x)", "min": 0.5, "max": 2, "step": 0.1},
	{"bit": 8, "property": &"enemyDamageMultiplier", "label": "Enemy damage (x)", "min": 0, "max": 5, "step": 0.25},
	{"bit": 0, "property": &"endless_enemyIncrease", "label": "Enemy increase per wave (0.1 = 10%)", "min": 0, "max": 1, "step": 0.05},
	{"bit": 15, "property": &"endless_healthIncrease", "label": "Enemy health increase per wave", "min": 0, "max": 1, "step": 0.01},
	{"bit": 1, "property": &"endless_useTierInstead", "label": "Use tier points instead"},
	{"bit": 2, "property": &"endless_tierIncreaseMin", "label": "Min tier points per wave", "min": 0, "max": 50, "step": 1},
	{"bit": 2, "property": &"endless_tierIncreaseMax", "label": "Max tier points per wave", "min": 0, "max": 50, "step": 1},
	{"bit": 4, "property": &"endless_bossWaves", "label": "Boss every N waves (0 = none)", "min": 0, "max": 50, "step": 1},
	{"bit": 11, "property": &"playerHealthMultiplier", "label": "Player health (x)", "min": 0.25, "max": 5, "step": 0.25},
	{"bit": 12, "property": &"playerManaRegenMultiplier", "label": "Mana regen (x)", "min": 0, "max": 5, "step": 0.25},
	{"bit": 10, "property": &"xpMultiplier", "label": "XP gain (x)", "min": 0.25, "max": 5, "step": 0.25},
	{"bit": 13, "property": &"upgradeChoices", "label": "Upgrade choices", "min": 1, "max": 5, "step": 1},
]

@export var gameScene: PackedScene

@export var gamemodeList: Array[GameMode]
@export var mapList: Array[LevelSelect]


@onready var modes = $Tabs/Modes
@onready var mode_settings = $Tabs/Scroll/ModeSettings
@onready var maps = $Maps

@onready var s_mode = $Selection/SelectedMode
@onready var s_map = $Selection/SelectedMap
@onready var confirm: TextureButton = $Selection/Confirm


var current_mode: GameMode ## Copie modifiable du mode choisi.
var current_map: LevelSelect

var _endless_inputs: Array[Control] = [] ## Réglages qui n'ont d'effet qu'en mode endless.


func _ready() -> void:
	DiscordManager.set_preparing()
	fill_menu()
	reload_selected_data()


func fill_menu() -> void:
	for map in mapList:
		_add_button(maps, map.levelName, map.levelIcon, _on_map_pressed.bind(map))
	
	for mode in gamemodeList:
		_add_button(modes, mode.modeName, mode.modeIcon, _on_mode_pressed.bind(mode))


func _add_button(parent: Node, text: String, icon: Texture2D, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.icon = icon
	button.add_theme_constant_override("icon_max_width", 128)
	button.pressed.connect(callback)
	parent.add_child(button)


func reload_selected_data() -> void:
	s_mode.text = "Mode: " + (current_mode.modeName if current_mode else "-")
	s_map.text = "Map: " + (current_map.levelName if current_map else "-")
	confirm.disabled = current_mode == null or current_map == null


func reload_settings() -> void:
	for child in mode_settings.get_children():
		mode_settings.remove_child(child)
		child.queue_free()
	_endless_inputs.clear()
	
	if current_mode.allowPresets:
		var presets := preload("res://scripts/ui/preset_bar.gd").new()
		presets.mode = current_mode
		presets.properties = SETTINGS.map(func(s): return s.property)
		presets.loaded.connect(reload_settings)
		presets.set_meta(&"extra", true)
		mode_settings.add_child(presets)
	
	for setting in SETTINGS:
		if current_mode.editable & (1 << setting.bit):
			_create_entry(setting)
	if current_mode.editable & (1 << 18):
		_create_pool("Enemies", [&"enemyPool", &"endless_enemyPool"])
		_create_pool("Bosses", [&"bossPool", &"endless_bossPool"])
	_update_locks()


func _create_entry(setting: Dictionary) -> void:
	var row := HBoxContainer.new()
	mode_settings.add_child(row)
	
	var label := Label.new()
	label.text = setting.label
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	
	var value = current_mode.get(setting.property)
	var input: Control
	if value is bool:
		var check := CheckButton.new()
		check.button_pressed = value
		check.toggled.connect(func(on: bool):
			current_mode.set(setting.property, on)
			_update_locks())
		input = check
	else:
		var spin := SpinBox.new()
		# Bornes et pas avant la valeur, sinon elle est tronquée.
		spin.min_value = setting.min
		spin.max_value = setting.max
		spin.step = setting.step
		spin.value = value
		spin.value_changed.connect(func(v: float): current_mode.set(setting.property, v))
		input = spin
	input.custom_minimum_size.x = 120
	row.add_child(input)
	
	if String(setting.property).begins_with("endless_") and setting.property != &"endless_enable":
		_endless_inputs.append(input)
	
	# Valeur de référence (le premier mode de la liste, "Classic").
	var reference := Label.new()
	reference.custom_minimum_size.x = 130
	reference.modulate.a = 0.6
	if not current_mode.locked:
		reference.text = "Default: " + _format_value(gamemodeList[0].get(setting.property))
	row.add_child(reference)


## Cases à cocher : tous les ennemis connus des modes.
func _create_pool(title: String, properties: Array) -> void:
	var known: Array = []
	for mode in gamemodeList:
		for property in properties:
			for enemy in mode.get(property):
				if not enemy in known:
					known.append(enemy)
	var box := HFlowContainer.new()
	box.set_meta(&"extra", true)
	mode_settings.add_child(box)
	var label := Label.new()
	label.text = title + ":"
	box.add_child(label)
	for enemy in known:
		var check := CheckBox.new()
		check.text = enemy.enemyName
		check.button_pressed = enemy in current_mode.get(properties[0])
		check.toggled.connect(func(on: bool):
			for property in properties:
				var pool: Array[Enemy] = current_mode.get(property).duplicate() # Ne pas modifier l'original.
				pool.erase(enemy)
				if on:
					pool.append(enemy)
				current_mode.set(property, pool))
		box.add_child(check)


func _format_value(value: Variant) -> String:
	if value is bool:
		return "On" if value else "Off"
	return String.num(value, 2).trim_suffix(".0")


## Grise les réglages verrouillés, ou sans effet hors du mode endless.
func _update_locks() -> void:
	for row in mode_settings.get_children():
		if row.has_meta(&"extra"):
			continue
		var input := row.get_child(1)
		var disabled: bool = current_mode.locked or (input in _endless_inputs and not current_mode.endless_enable)
		if input is SpinBox:
			input.editable = not disabled
		else:
			input.disabled = disabled


func create_game() -> void:
	GameSession.mode = current_mode
	GameSession.level = current_map.levelScene
	if LANNetwork.is_host:
		LANNetwork.start_map(current_mode, current_map.levelScene.resource_path)
		return
	get_tree().change_scene_to_packed(gameScene)


func _on_mode_pressed(mode: GameMode) -> void:
	current_mode = mode.duplicate() # La ressource d'origine reste intacte.
	reload_settings()
	reload_selected_data()


func _on_map_pressed(map: LevelSelect) -> void:
	current_map = map
	reload_selected_data()


func _on_confirm_pressed() -> void:
	create_game()
