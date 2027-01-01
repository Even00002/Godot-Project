# Titre: UI
# Auteur: Aaron Berclaz

extends Control

@onready var HBar = $Bars/HealthBar
@onready var MBar = $Bars/ManaBar
@onready var XBar = $BottomBar/XpBar

@onready var DashBar = $Header/DashCounter
@onready var ParryBar = $SideContainer/ParryBar
@onready var SpellFrame = $SideContainer/SpellFrame

@onready var WaveLabel = $Header/WaveLabel
@onready var EnemiesLabel = $Header/EnemiesLabel

@onready var main = get_parent().get_parent()

var _vignette: ShaderMaterial
var _boss_box: VBoxContainer
var _boss_bars: Dictionary = {} # boss -> {panel, bar, label}
var _quest_box: VBoxContainer
var _quest_panels: VBoxContainer
var _quest_labels: Dictionary = {}
var _last_spell: Spell


func _ready() -> void:
	_create_dash_nodes()
	DashBar.add_theme_constant_override("separation", -4)
	process_mode = Node.PROCESS_MODE_ALWAYS # La boss bar disparaît même si un menu s'ouvre.
	HBar.max_value = main.player_node.max_health
	MBar.max_value = main.player_node.max_mana
	XBar.max_value = main.player_node.xp_to_next_level + main.player_node.xp
	_create_vignette()
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var margin := 360 if Settings.touch_controls else 250 # Place pour les boutons tactiles.
	_boss_box.offset_left = margin
	_boss_box.offset_right = -margin
	_boss_box.offset_bottom = -40
	_boss_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_box)
	_create_quest_box()
	QuestManager.active_quests_changed.connect(_refresh_quests)
	QuestManager.quest_progress_changed.connect(_update_quest_progress)
	_refresh_quests()

func _process(_delta: float) -> void:
	update_bar()
	update_dash()
	update_parry()
	update_spell()
	update_labels()
	update_vignette()
	update_boss_bars()


func update_bar(): 
	if not is_instance_valid(main.player_node):
		return
	# Les maximums changent avec le mode de jeu et les upgrades.
	HBar.max_value = main.player_node.max_health
	MBar.max_value = main.player_node.max_mana
	XBar.max_value = main.player_node.xp_to_next_level
	HBar.value = main.player_node.current_health
	MBar.value = main.player_node.current_mana
	XBar.value = main.player_node.xp


func update_labels():
	WaveLabel.text = str("Wave: ", main.current_wave_idx)
	EnemiesLabel.text = str("Enemies Left: ", str(main._alive_count(), " / ", str(len(main.current_wave))))


func update_dash():
	if not is_instance_valid(main.player_node):
		return
	var max_dash: int = main.player_node.max_dash
	if DashBar.get_child_count() != max_dash:
		_create_dash_nodes()
	var dash_count: int = main.player_node.current_dash
	var reload_progress := 0.0
	if dash_count < max_dash and not main.player_node.dashReloadTimer.is_stopped():
		reload_progress = 1.0 - main.player_node.dashReloadTimer.time_left / main.player_node.dash_reload
	for index in max_dash:
		var bar: TextureProgressBar = DashBar.get_child(index)
		if index < dash_count:
			bar.value = 1.0
		elif index == dash_count:
			bar.value = clampf(reload_progress, 0.0, 1.0)
		else:
			bar.value = 0.0


func update_parry() -> void:
	if not is_instance_valid(main.player_node):
		return
	var duration = main.player_node.parry_cooldown_duration
	var left = main.player_node.parry_cooldown_left
	if not get_tree().paused and left > 0.0:
		left = maxf(0.0, left - get_process_delta_time())
		main.player_node.parry_cooldown_left = left
	ParryBar.value = 1.0 if left <= 0.0 else clampf(1.0 - left / duration, 0.0, 1.0)


func update_spell() -> void:
	if not is_instance_valid(main.player_node) or main.player_node.spellList.is_empty():
		return
	var spell: Spell = main.player_node.spellList[main.player_node.current_spell]
	if spell != _last_spell:
		_last_spell = spell
		SpellFrame.set_spell(spell)


func _create_dash_nodes():
	if not is_instance_valid(main.player_node):
		return
	var base: TextureProgressBar = DashBar.get_child(0)
	for child in DashBar.get_children():
		if child != base:
			child.queue_free()
			DashBar.remove_child(child)
	for index in range(1, main.player_node.max_dash):
		var copy := base.duplicate()
		DashBar.add_child(copy)


func _create_vignette() -> void:
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://shaders/low_health.gdshader")
	rect.material = _vignette
	add_child(rect)
	move_child(rect, 0) # Sous les barres.


func update_vignette() -> void:
	if not is_instance_valid(main.player_node):
		return
	var ratio: float = main.player_node.current_health / main.player_node.max_health
	var strength := 0.0 if ratio > 0.3 else 0.4 + (0.3 - maxf(ratio, 0.0))
	_vignette.set_shader_parameter(&"strength", strength)


func update_boss_bars() -> void:
	for boss in get_tree().get_nodes_in_group(&"Bosses"):
		if not _boss_bars.has(boss):
			_add_boss_bar(boss)
		var entry: Dictionary = _boss_bars[boss]
		entry.bar.value = boss.current_health
		entry.label.text = "%s  %d / %d" % [boss.bossRes.bossName, maxi(boss.current_health, 0), boss.bossRes.enemyHealth]
	
	for boss in _boss_bars.keys():
		if not is_instance_valid(boss):
			_boss_bars[boss].panel.queue_free()
			_boss_bars.erase(boss)


func _add_boss_bar(boss: Node) -> void:
	var panel := VBoxContainer.new()
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = boss.bossRes.enemyHealth
	bar.show_percentage = false
	bar.custom_minimum_size.y = 18
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.1, 0.1)
	bar.add_theme_stylebox_override("fill", fill)
	panel.add_child(bar)
	_boss_box.add_child(panel)
	_boss_bars[boss] = {"panel": panel, "bar": bar, "label": label}


func _create_quest_box() -> void:
	_quest_box = VBoxContainer.new()
	_quest_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_box.offset_left = -360
	_quest_box.offset_right = -20
	_quest_box.offset_top = 20
	_quest_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_quest_box.grow_vertical = Control.GROW_DIRECTION_END
	_quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header := Label.new()
	header.text = "ACTIVE QUESTS"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_theme_font_size_override(&"font_size", 15)
	_quest_box.add_child(header)
	_quest_panels = VBoxContainer.new()
	_quest_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_box.add_child(_quest_panels)
	add_child(_quest_box)


func _refresh_quests() -> void:
	for child in _quest_panels.get_children():
		child.queue_free()
	_quest_labels.clear()
	var active := QuestManager.get_active_quests()
	_quest_box.visible = not active.is_empty()
	for entry in active:
		var quest: QuestData = entry.quest
		var panel := PanelContainer.new()
		panel.custom_minimum_size.x = 340
		panel.size_flags_horizontal = Control.SIZE_SHRINK_END
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.07, 0.08, 0.92)
		style.border_color = Color(0.72, 0.55, 0.24, 0.95)
		style.set_border_width_all(1)
		style.set_content_margin_all(10)
		panel.add_theme_stylebox_override(&"panel", style)
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", 13)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
		_quest_panels.add_child(panel)
		_quest_labels[entry.id] = {
			"label": label,
			"description": quest.description,
			"title": quest.title,
			"target": quest.target_count,
		}
		_update_quest_label(entry.id, int(entry.progress))


func _update_quest_progress(quest_id: String, current: int, _target: int) -> void:
	if _quest_labels.has(quest_id):
		_update_quest_label(quest_id, current)


func _update_quest_label(quest_id: String, current: int) -> void:
	var entry: Dictionary = _quest_labels[quest_id]
	var label: Label = entry.label
	label.text = "%s\n%s\n%d / %d" % [entry.title, entry.description, current, entry.target]
