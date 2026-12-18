class_name UpgradeCard
extends Button

## Un cadre par rareté, dans l'ordre de Upgrade.Rarity. Optionnel.
@export var rarity_frames: Array[Texture2D]

@onready var frame: TextureRect = $Frame
@onready var icon_rect: TextureRect = $Icon
@onready var name_label: Label = $NameLabel
@onready var desc_label: Label = $DescLabel


# À appeler une fois la carte ajoutée à l'arbre (les @onready doivent être prêts).
func setup(upgrade: Upgrade, card_scale: float = 1.0) -> void:
	name_label.text = upgrade.upgradeName
	desc_label.text = upgrade.upgradeDescription
	icon_rect.texture = upgrade.upgradeIcon
	
	# La police suit la taille de la carte.
	for label: Label in [name_label, desc_label]:
		var base_size := label.get_theme_font_size("font_size")
		label.add_theme_font_size_override("font_size", maxi(8, roundi(base_size * card_scale)))
	
	var rarity := int(upgrade.upgradeRarity)
	if rarity < rarity_frames.size() and rarity_frames[rarity] != null:
		frame.texture = rarity_frames[rarity]
