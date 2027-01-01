# Titre: Boutique et personnalisation
# Auteur: ClaudeAI

extends Control

signal closed

var wardrobe_only := false
var _root: HBoxContainer
var _preview: Node2D
var _message: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = HBoxContainer.new()
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	_root.add_theme_constant_override("separation", 60)
	add_child(_root)
	_preview = Node2D.new()
	_preview.process_mode = Node.PROCESS_MODE_ALWAYS
	_preview.name = "Visual"
	var body := Sprite2D.new()
	body.name = "CharSprite"
	body.scale = Vector2(0.4, 0.4)
	body.z_index = 1
	_preview.add_child(body)
	_preview.position = Vector2(576, 340)
	add_child(_preview)
	_build()


func _column() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 260
	_root.add_child(box)
	return box


func _label(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	parent.add_child(label)


func _button(parent: Node, text: String, callback: Callable) -> TextTextureButton:
	var button := TextTextureButton.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _build() -> void:
	for child in _root.get_children():
		child.queue_free()
	
	if not wardrobe_only:
		var shop := _column()
		_label(shop, "COINS: %d" % Profile.coins)
		_label(shop, "STANDING")
		for faction in [&"wandering_mage", &"inquisitor"]:
			_label(shop, "%s: %d" % [String(faction).capitalize(), int(Profile.standing.get(faction, 0))])
		for crate in Profile.CRATES:
			var left := Profile.crate_loot(crate).size()
			var button := _button(shop, "%s - %d coins (%d left)" % [crate.name, crate.price, left], _on_buy.bind(crate))
			button.disabled = left == 0 or Profile.coins < crate.price
		_label(shop, _message)
		_button(shop, "BACK", _on_back)
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.add_child(spacer)
	
	var wardrobe := _column()
	_color_picker(wardrobe, "SKIN COLOR", &"skin")
	_color_picker(wardrobe, "HAIR COLOR", &"hair_color")
	_color_picker(wardrobe, "EYE COLOR", &"eye_color")
	var names := ["HAT", "HAIRS", "EYES", "AURA", "SKIN"]
	for slot in names.size():
		_label(wardrobe, names[slot])
		var option := OptionButton.new()
		option.add_item("Default" if slot == Cosmetic.Slot.SKIN else "None")
		option.set_item_metadata(0, "")
		for id in Profile.catalog:
			if Profile.catalog[id].slot == slot and Profile.owns(id):
				option.add_item(Profile.catalog[id].displayName)
				option.set_item_metadata(option.item_count - 1, id)
				if Profile.equipped[slot] == id:
					option.select(option.item_count - 1)
		option.item_selected.connect(func(index: int):
			Profile.equipped[slot] = option.get_item_metadata(index)
			Profile.apply_to(_preview))
		option.get_popup().process_mode = Node.PROCESS_MODE_ALWAYS
		wardrobe.add_child(option)
	if wardrobe_only:
		_button(wardrobe, "CLOSE", _on_back)
	Profile.apply_to(_preview)


func _color_picker(parent: Node, title: String, property: StringName) -> void:
	_label(parent, title)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size.y = 28
	picker.edit_alpha = false
	picker.color = Profile.get(property)
	picker.color_changed.connect(func(color: Color):
		Profile.set(property, color)
		Profile.apply_to(_preview))
	var picker_popup := picker.get_picker().get_parent()
	if picker_popup != null:
		picker_popup.process_mode = Node.PROCESS_MODE_ALWAYS
	picker.get_picker().process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(picker)


func _on_buy(crate: Dictionary) -> void:
	var item := Profile.open_crate(crate)
	_message = "Unlocked: " + item.displayName if item else ""
	_build()


func _on_back() -> void:
	Profile.save()
	if wardrobe_only:
		closed.emit()
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
