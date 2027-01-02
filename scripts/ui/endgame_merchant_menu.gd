# Titre: Endgame Merchant Menu
# Auteur: ClaudeAI

extends CanvasLayer

var pool: EndgameUpgradePool


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := $Panel/Column/Back as Button
	if not back.pressed.is_connected(_on_back):
		back.pressed.connect(_on_back)


func open(new_pool: EndgameUpgradePool) -> void:
	pool = new_pool
	_build()
	show()
	PauseManager.request_pause(&"endgame_merchant")


func _build() -> void:
	for child in $Panel/Column/List.get_children():
		child.queue_free()
	$Panel/Column/Ichor.text = "ICHOR: %d" % Profile.ichor
	if pool == null:
		return
	for upgrade in pool.upgrades:
		if upgrade == null:
			continue
		var owned := String(upgrade.id) in Profile.endgame_upgrades
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 220)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		var preview := TextureRect.new()
		preview.custom_minimum_size = Vector2(96, 96)
		preview.texture = upgrade.visual_texture
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(preview)
		var name_label := Label.new()
		name_label.text = upgrade.upgrade_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(name_label)
		var description := Label.new()
		description.text = upgrade.description
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.y = 48
		column.add_child(description)
		var price := Label.new()
		price.text = "OWNED" if owned else "%d ICHOR" % upgrade.price_ichor
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(price)
		var button := Button.new()
		button.text = "OWNED" if owned else "BUY"
		button.disabled = owned or Profile.ichor < upgrade.price_ichor
		button.pressed.connect(_buy.bind(upgrade))
		column.add_child(button)
		$Panel/Column/List.add_child(card)


func _buy(upgrade: EndgameUpgrade) -> void:
	if upgrade == null or String(upgrade.id) in Profile.endgame_upgrades or Profile.ichor < upgrade.price_ichor:
		return
	Profile.ichor -= upgrade.price_ichor
	Profile.endgame_upgrades.append(String(upgrade.id))
	Profile.save()
	_build()


func _on_back() -> void:
	PauseManager.release_pause(&"endgame_merchant")
	queue_free()
