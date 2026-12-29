class_name UpgradeCard
extends Button


const NAME_RECT := Rect2(0.12, 0.0, 0.76, 0.093)
const ICON_RECT := Rect2(0.15, 0.27, 0.70, 0.22)
const DESC_RECT := Rect2(0.073, 0.505, 0.85, 0.447)
#const NAME_RECT := Rect2(0.085, 0.023, 0.0168, 0.025)
#const ICON_RECT := Rect2(0.15, 0.27, 0.70, 0.22)
#const DESC_RECT := Rect2(0.090, 0.0166, 0.0157, 0.0127)


## Un cadre par rareté, dans l'ordre de Upgrade.Rarity. Optionnel.
@export var rarity_frames: Array[Texture2D]

@onready var frame: TextureRect = $Frame
@onready var icon_rect: TextureRect = $Icon
@onready var name_label: Label = $NameLabel
@onready var desc_label: Label = $DescLabel



func _ready() -> void:
	print(name_label.get_rect())
	print(desc_label.get_rect())
	print(icon_rect.get_rect())
	
	#_place(name_label, NAME_RECT)
	#_place(icon_rect, ICON_RECT)
	#_place(desc_label, DESC_RECT)


func _place(node: Control, rect: Rect2) -> void:
	node.anchor_left = rect.position.x
	node.anchor_top = rect.position.y
	node.anchor_right = rect.end.x
	node.anchor_bottom = rect.end.y
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH


# À appeler une fois la carte ajoutée à l'arbre (les @onready doivent être prêts).
func setup(upgrade: Upgrade, card_scale: float = 1.0) -> void:
	name_label.text = upgrade.upgradeName
	desc_label.text = upgrade.upgradeDescription
	frame.texture = upgrade.upgradeIcon
	name_label.label_settings = upgrade.upgradeStyle
	desc_label.label_settings = upgrade.upgradeStyle

	_place(name_label, NAME_RECT)
	_place(icon_rect, ICON_RECT)
	_place(desc_label, DESC_RECT)
	name_label.clip_text = false
	desc_label.clip_text = false
	name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	desc_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	
	# La police suit la taille de la carte.
	for label: Label in [name_label, desc_label]:
		var base_size := label.get_theme_font_size("font_size")
		label.add_theme_font_size_override("font_size", maxi(10, roundi(base_size * card_scale)))
	
	var rarity := int(upgrade.upgradeRarity)
	if rarity < rarity_frames.size() and rarity_frames[rarity] != null:
		frame.texture = rarity_frames[rarity]
