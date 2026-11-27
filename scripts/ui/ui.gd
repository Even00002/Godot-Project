# Titre: UI
# Auteur: Aaron Berclaz

extends Control

@onready var HBar = $Bars/HealthBar
@onready var MBar = $Bars/ManaBar

@onready var player = get_parent().get_child(0)


func _ready() -> void:
	HBar.max_value = player.max_health
	MBar.max_value = player.max_mana


func _process(_delta: float) -> void:
	update_bar()


func update_bar(): 
	HBar.value = player.current_health
	MBar.value = player.current_mana
