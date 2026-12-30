# Titre: Merchant Event
# Auteur: ClaudeAI et KayrosSteelhand (Louan Baconnier)

class_name TraderEvent
extends Node2D

signal finished

@export var trader_pool_folder: String = "res://resources/traders/"

const OFFER_SCENE := preload("res://scenes/ui/trader_offer.tscn")

@onready var sprite = $Sprite

var player: Variant
var game_logic: Variant
var merchant = TraderMerchant
var _near_player := false
var _opened := false
var _offers: Array[Resource] = []
var _prices: Array[int] = []
var _ui: CanvasLayer

func _ready() -> void:
	add_to_group("Interactables")
	$Prompt.text = "TRADER  •  " + ("Tap USE" if Settings.touch_controls else "Press F")
	$InteractionArea.body_entered.connect(func(body):
		if body == player:
			_near_player = true
	)
	$InteractionArea.body_exited.connect(func(body):
		if body == player:
			_near_player = false
	)
	_roll_offers()
	sprite.set_texture(merchant.merchantTexture)

func can_interact(who: Node2D) -> bool:
	return who == player and _near_player and not _opened

func interact(_who: Node2D) -> void:
	_open_shop()

func _roll_offers() -> void:
	var merchants: Array[TraderMerchant] = []
	for file in ResourceLoader.list_directory(trader_pool_folder):
		if file.ends_with(".tres"):
			merchant = load(trader_pool_folder + file) as TraderMerchant
			if merchant != null:
				merchants.append(merchant)
	if merchants.is_empty():
		push_warning("No trader merchant resources found in %s" % trader_pool_folder)
		return
	var total := 0.0
	for merchant in merchants:
		total += merchant.weight
	var roll := randf() * total
	var selected: TraderMerchant = merchants[0]
	for merchant in merchants:
		roll -= merchant.weight
		if roll <= 0.0:
			selected = merchant
			break
	merchant = selected # Sinon l'image serait celle du dernier fichier chargé.
	var pool: Array[Resource] = []
	for folder in selected.offerFolders:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with(".tres"):
				var item := load(folder + file) as Resource
				if item != null and (item is Weapon or item is Upgrade or item is Projectile or item is Trinket):
					pool.append(item)
	pool.shuffle()
	for item in pool:
		if _offers.size() >= 3: break
		if item not in _offers:
			if not item.traderLocked:
				_offers.append(item)
	while _offers.size() < 3:
		var fallback: Resource = player.upgrade_pool.upgrades.pick_random() if not player.upgrade_pool.upgrades.is_empty() else null
		if fallback == null: break
		_offers.append(fallback)
	for item in _offers:
		_prices.append(item.trinketPrice if item is Trinket else (8 if item is Upgrade else 20 if item is Weapon else 15))

func _open_shop() -> void:
	_opened = true
	_ui = CanvasLayer.new()
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	PauseManager.request_pause(&"trader")
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-260, -150)
	_ui.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "TRADER — Coins : %d" % player.coins
	column.add_child(title)
	if not merchant.greetings.is_empty():
		var line := Label.new()
		line.text = "%s: \"%s\"" % [merchant.merchantName, merchant.greetings.pick_random()]
		line.custom_minimum_size.x = 480
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(line)
	for i in _offers.size():
		var item := _offers[i]
		var button := OFFER_SCENE.instantiate() as Button
		button.text = "%s — %d coins" % [_item_name(item), _prices[i]]
		button.disabled = player.coins < _prices[i] or (item is Trinket and player.trinkets.size() >= 3)
		button.pressed.connect(_buy.bind(i))
		column.add_child(button)
	var decline := Button.new()
	decline.text = "Exit"
	decline.pressed.connect(_finish)
	column.add_child(decline)

func _item_name(item: Resource) -> String:
	if item is Weapon: return item.weaponName
	if item is Upgrade: return item.upgradeName
	if item is Trinket: return item.trinketName
	if item is Projectile: return item.resource_name
	return item.resource_name

func _buy(index: int) -> void:
	if index >= _offers.size() or player.coins < _prices[index]: return
	var item := _offers[index]
	if player.buy_trader_item(item):
		player.coins -= _prices[index]
		_finish()

func _finish() -> void:
	if _ui != null:
		_ui.queue_free()
		PauseManager.release_pause(&"trader")
	finished.emit()
	queue_free()
