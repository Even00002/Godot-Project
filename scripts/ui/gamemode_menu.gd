extends Control


@export var gameScene: PackedScene


@export var gamemodeList: Array[GameMode]
@export var mapList: Array[LevelSelect]


@onready var modes = $Tabs/Modes
@onready var mode_settings = $Tabs/ModeSettings
@onready var maps = $Maps

@onready var s_mode = $Selection/SelectedMode
@onready var s_map = $Selection/SelectedMap


var current_mode: GameMode
var current_map: LevelSelect




func _ready() -> void:
	fill_menu()
	config_buttons()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	reload_selected_data()


func fill_menu():
	for map in mapList:
		var new_button = Button.new()
		maps.add_child(new_button)
		new_button.icon = map.levelIcon
		new_button.text = map.levelName
		new_button.name = map.buttonName
	
	for mode in gamemodeList:
		var new_button = Button.new()
		modes.add_child(new_button)
		new_button.icon = mode.modeIcon
		new_button.text = mode.modeName
		new_button.name = mode.buttonName


func config_buttons():
	var mode_buttons = modes.get_children()
	for b: Button in mode_buttons:
		var pressed = Callable(self, "_on_mode_pressed").bind(b)
		b.pressed.connect(pressed)
	
	var map_buttons = maps.get_children()
	for b: Button in map_buttons:
		var pressed = Callable(self, "_on_map_pressed").bind(b)
		b.pressed.connect(pressed)


func mode_selected(mode_name):
	for m in gamemodeList:
		if m.buttonName == mode_name:
			current_mode = m
			reload_settings()
		else:
			print(m.buttonName, mode_name)


func map_selected(map_name):
	for m in mapList:
		if m.buttonName == map_name:
			current_map = m
			reload_settings()
		else:
			print(m.buttonName, map_name)


func reload_selected_data():
	if current_map != null:
		s_map.text = current_map.levelName
	if current_mode != null:
		s_mode.text = current_mode.modeName


func reload_settings():
	for child in mode_settings.get_children():
		child.queue_free()
	
	for setting in current_mode.editable:
		if setting == 0:
			create_entry(SpinBox, "Enemy Increase (+x% per wave) : ", 0.01, "EnemyIncrease")
		if setting == 1:
			create_entry(CheckButton, "Use Tier Increase instead : ", 0, "UseTier")
		if setting == 2:
			create_entry(SpinBox, "Min Tier Increase per wave : ", 1, "MinTier")
			create_entry(SpinBox, "Max Tier Increase per wave : ", 1, "MaxTier")
		if setting == 3:
			create_entry(SpinBox, "Time between waves : ", 0.5, "WaveTime")
		if setting == 4:
			create_entry(SpinBox, "Boss Waves : ", 1, "BossWaves")
		if setting == 5:
			create_entry(SpinBox, "Wave Amount (<0 means endless) : ", 1, "WaveAmount")


func read_settings():
	var increase_override: float
	var tier_instead: bool
	var min_tier_override: int
	var max_tier_override: int
	var wave_delay_override: float
	var boss_waves_override: int
	var wave_amount_override: int
	
	for container in mode_settings:
		var entry = container.get_child(1)
		if entry.name == "EnemyIncrease":
			increase_override = entry.get_value()
		if entry.name == "UseTier":
			tier_instead = entry.get_value()
		if entry.name == "MinTier":
			min_tier_override = entry.get_value()
		if entry.name == "MaxTier":
			max_tier_override = entry.get_value()
		if entry.name == "WaveTime":
			wave_delay_override = entry.get_value()
		if entry.name == "BossWaves":
			boss_waves_override = entry.get_value()
		if entry.name == "WaveAmount":
			wave_amount_override = entry.get_value()
		
	if increase_override != null:
		current_mode.endless_enemyIncrease = increase_override
	if tier_instead != null:
		current_mode.endless_useTierInstead = tier_instead
	if tier_instead == true:
		if min_tier_override != null:
			current_mode.endless_tierIncreaseMin = min_tier_override
		if max_tier_override != null:
			current_mode.endless_tierIncreaseMax = max_tier_override
	if wave_delay_override != null:
		current_mode.waveWait = wave_delay_override
	if boss_waves_override != null:
		current_mode.endless_bossWaves = boss_waves_override
	if wave_amount_override != null:
		current_mode.endless_winWave = wave_amount_override


func create_entry(type, example, step, entry_name):
	var new_entry_point = HBoxContainer.new()
	mode_settings.add_child(new_entry_point)
	var new_entry_tooltip = Label.new()
	new_entry_point.add_child(new_entry_tooltip)
	new_entry_tooltip.text = example
	var new_entry = type.new()
	new_entry_point.add_child(new_entry)
	new_entry.name = entry_name
	new_entry_point.name = str(entry_name, "Container")
	new_entry_tooltip.name = str(entry_name, "Tooltip")
	if type == SpinBox:
		new_entry.min_value = -255
		new_entry.max_value = 255
		new_entry.step = step


func create_game():
	# Find a way to set the game scene parameters and values to the one in the current_mode.
	get_tree().change_scene_to_packed(gameScene)


func _on_mode_pressed(btn: Button) -> void:
	mode_selected(btn.name)


func _on_map_pressed(btn: Button) -> void:
	map_selected(btn.name)


func _on_confirm_pressed() -> void:
	read_settings()
	create_game()
