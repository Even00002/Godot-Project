# Titre: Menu Achievements
# Auteur: Kayros Steelhand (Louan Baconnier et ClaudeAI)

extends Control


func _ready() -> void:
	var list := $Margin/Column/Scroll/List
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
	$Margin/Column/Back.pressed.connect(func():
		if Achievements.return_to_shop:
			Achievements.return_to_shop = false
			get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
