# Titre: Quest Menu
# Auteur: ClaudeAI

extends CanvasLayer

var faction: StringName
var _buttons: Array[Button] = []


func _ready() -> void:
	QuestManager.offers_changed.connect(_refresh)
	$Back.pressed.connect(queue_free)
	_refresh(faction)


func open(new_faction: StringName) -> void:
	faction = new_faction
	_refresh(faction)
	show()


func _refresh(_faction: StringName = &"") -> void:
	if _faction != &"" and _faction != faction:
		return
	for child in $Panel/Column/Offers.get_children():
		child.queue_free()
	for entry in QuestManager.get_offers(faction):
		var quest: QuestData = entry.data
		var button := Button.new()
		button.text = "%s\n%s\nRewards: %s" % [quest.title, quest.description, _reward_text(quest)]
		button.custom_minimum_size.y = 92
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.focus_mode = Control.FOCUS_ALL
		button.disabled = QuestManager.accepted.has(faction)
		button.pressed.connect(_accept.bind(entry.id))
		$Panel/Column/Offers.add_child(button)


func _reward_text(quest: QuestData) -> String:
	var rewards: Array[String] = []
	if quest.reward_coins > 0:
		rewards.append("%d coins" % quest.reward_coins)
	if quest.reward_standing > 0:
		rewards.append("+%d standing" % quest.reward_standing)
	if not String(quest.reward_cosmetic).is_empty():
		rewards.append(String(quest.reward_cosmetic))
	return ", ".join(rewards) if not rewards.is_empty() else "None"


func _accept(quest_id: String) -> void:
	if QuestManager.accept(faction, quest_id):
		_refresh(faction)
