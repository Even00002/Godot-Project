# Titre: Shop Item
# Auteur: ClaudeAI

class_name ShopItem
extends Resource

@export var item: Resource
@export var price: int = 10
@export var faction: StringName
@export var standing: int = 0
@export var weight: float = 1.0
@export var lines: Array[String] = []
