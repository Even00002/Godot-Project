# Titre: Pluie de météores
# Auteur: ClaudeAI

class_name MeteorAbility
extends AttackAbility

const Meteor := preload("res://scripts/enemies/hazards/meteor.gd")

@export var count: int = 8
@export var radius: float = 70.0
@export var windup: float = 1.0 ## Warning time of each meteor.
@export var interval: float = 0.15 ## Time between two meteors.
@export var damage: int = 20
@export var targetPlayerEvery: int = 4 ## Every Nth meteor falls on the player (0 = never).
@export var area: Rect2 = Rect2(0, 0, 2050, 1130) ## Where meteors can fall (whole map).
@export var decal_texture: Texture2D ## Optional temporary decal at impact.
@export_range(0.0, 10.0, 0.1) var decal_duration: float = 2.0
@export_range(0.01, 2.0, 0.01) var decal_scale: float = 0.12


func _execute(boss, _iteration: int, damage_multiplier: float) -> void:
	handles_shake = true
	for i in count:
		var meteor := Meteor.new()
		meteor.radius = radius
		meteor.windup = windup
		meteor.damage = roundi(damage * damage_multiplier)
		meteor.player = boss.player
		meteor.decal_texture = decal_texture
		meteor.decal_duration = decal_duration
		meteor.decal_scale = decal_scale
		meteor.impacted.connect(_shake)
		boss.get_parent().get_parent().add_child(meteor)
		if targetPlayerEvery > 0 and i % targetPlayerEvery == 0:
			meteor.global_position = boss.player.global_position
		else:
			meteor.global_position = area.position + Vector2(randf(), randf()) * area.size
		if not await wait(boss, interval):
			return
	await wait(boss, windup)
