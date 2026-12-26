# Titre: UI
# Auteur: Aaron Berclaz

extends Control

@onready var HBar = $Bars/HealthBar
@onready var MBar = $Bars/ManaBar
@onready var XBar = $BottomBar/XpBar

@onready var WaveLabel = $Header/WaveLabel
@onready var EnemiesLabel = $Header/EnemiesLabel

@onready var main = get_parent().get_parent()
@onready var player = main.player_node


func _ready() -> void:
	HBar.max_value = player.max_health
	MBar.max_value = player.max_mana
	XBar.max_value = player.xp_to_next_level + player.xp

func _process(_delta: float) -> void:
	update_bar()
	update_labels()


func update_bar(): 
	# Les maximums changent avec le mode de jeu et les upgrades.
	HBar.max_value = player.max_health
	MBar.max_value = player.max_mana
	XBar.max_value = player.xp_to_next_level
	HBar.value = player.current_health
	MBar.value = player.current_mana
	XBar.value = player.xp


func update_labels():
	WaveLabel.text = str("Wave: ", main.current_wave_idx)
	EnemiesLabel.text = str("Enemies Left: ", str(len(main.enemy_manager.get_children()), " / ", str(len(main.current_wave))))
