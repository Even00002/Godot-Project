# Titre: UI
# Auteur: Aaron Berclaz

extends Control

@onready var HBar = $Bars/HealthBar
@onready var MBar = $Bars/ManaBar
@onready var XBar = $BottomBar/XpBar

@onready var WaveLabel = $Header/WaveLabel
@onready var EnemiesLabel = $Header/EnemiesLabel

@onready var main = get_parent().get_parent()

var _vignette: ShaderMaterial
var _boss_box: VBoxContainer
var _boss_bars: Dictionary = {} # boss -> {panel, bar, label}


func _ready() -> void:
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

func _process(_delta: float) -> void:
	update_bar()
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
