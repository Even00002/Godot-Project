# Titre: Menu Achievements
# Auteur: Kayros Steelhand (Louan Baconnier et ClaudeAI)

extends Control


func _ready() -> void:
	var color = Color(0.055, 0.06, 0.08)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var title := Label.new()
	title.text = "ACHIEVEMENTS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var ids: Array = Achievements.catalog.keys()
	ids.sort()
	for id in ids:
		var achievement: Achievement = Achievements.catalog[id]
		var card := PanelContainer.new()
		list.add_child(card)
		var card_column := VBoxContainer.new()
		card.add_child(card_column)
		var name_label := Label.new()
		name_label.text = ("%s — UNLOCKED" if Achievements.is_unlocked(achievement.id) else "%s — LOCKED") % achievement.title
		card_column.add_child(name_label)
		var description := Label.new()
		description.text = achievement.description
		card_column.add_child(description)
		var current := int(Achievements.stats.get(String(achievement.stat), 0))
		var progress := Label.new()
		progress.text = "%d / %d" % [mini(current, achievement.target), achievement.target]
		card_column.add_child(progress)
	var back := Button.new()
	back.text = "BACK"
	back.pressed.connect(func():
		if Achievements.return_to_shop:
			Achievements.return_to_shop = false
			get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	column.add_child(back)
