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
		var button := TextTextureButton.new()
		button.text = "%s — %s" % [quest.title, quest.description]
		button.disabled = QuestManager.accepted.has(faction)
		button.pressed.connect(_accept.bind(entry.id))
		$Panel/Column/Offers.add_child(button)


func _accept(quest_id: String) -> void:
	if QuestManager.accept(faction, quest_id):
		_refresh(faction)
