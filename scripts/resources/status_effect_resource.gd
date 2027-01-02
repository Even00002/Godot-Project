class_name StatusEffect
extends Resource

enum Kind { SLOWED, BURN, POISON, STUN }

@export var effect_name: String = "Status"
@export var kind: Kind = Kind.SLOWED
@export var eff_duration: float = 1.0
@export var eff_value: float = 1.0
@export var tick_damage: int = 0
@export var tick_interval: float = 0.5
@export var tick_count: int = 1
@export var tint: Color = Color.WHITE
@export var particle_scene: PackedScene


func apply(target: Node, tree: SceneTree, duration: float = eff_duration, value: float = eff_value) -> void:
	if target == null:
		return
	if particle_scene != null:
		var particles := particle_scene.instantiate()
		target.add_child(particles)
		if particles is Node2D:
			particles.position = Vector2.ZERO
	match kind:
		Kind.SLOWED:
			_apply_slowed(target, tree, duration, value)
		Kind.BURN:
			_apply_burn(target, tree, duration, value)
		Kind.POISON:
			_apply_poison(target, tree, duration, value)
		Kind.STUN:
			_apply_stun(target, tree, duration)


func _apply_slowed(target: Node, tree: SceneTree, duration: float, value: float) -> void:
	target.speed_factor = value
	var visual := target.get_node_or_null("Visual")
	if visual != null:
		visual.modulate = tint
	var token: int = target.get_meta(&"slow_token", 0) + 1
	target.set_meta(&"slow_token", token)
	await tree.create_timer(duration, false).timeout
	if is_instance_valid(target) and target.get_meta(&"slow_token") == token:
		target.speed_factor = 1.0
		if visual != null:
			visual.modulate = Color.WHITE


func _apply_burn(target: Node, tree: SceneTree, duration: float, value: float) -> void:
	var burn := target.get_node_or_null("Burn")
	if burn == null:
		burn = preload("res://scripts/enemies/burn_effect.gd").new()
		burn.name = "Burn"
		target.add_child(burn)
	burn.damage = roundi(value)
	burn._left = maxi(1, tick_count)
	burn._time = 0.0
	_apply_tint(target, tree, duration)


func _apply_poison(target: Node, tree: SceneTree, duration: float, value: float) -> void:
	var poison := target.get_node_or_null("Poison")
	if poison == null:
		poison = preload("res://scripts/enemies/poison_effect.gd").new()
		poison.name = "Poison"
		target.add_child(poison)
	poison.damage = roundi(value)
	poison.ticks = maxi(1, ceili(duration))
	poison._elapsed = 0.0
	_apply_tint(target, tree, duration)


func _apply_stun(target: Node, tree: SceneTree, duration: float) -> void:
	if "stun_time" in target:
		target.stun_time = duration * (0.5 if "bossRes" in target else 1.0)
	var visual := target.get_node_or_null("Visual")
	if visual != null:
		visual.modulate = tint
	await tree.create_timer(duration, false).timeout
	if is_instance_valid(target) and visual != null:
		visual.modulate = Color.WHITE


func _apply_tint(target: Node, tree: SceneTree, duration: float) -> void:
	var visual := target.get_node_or_null("Visual")
	if visual == null:
		return
	visual.modulate = tint
	await tree.create_timer(duration, false).timeout
	if is_instance_valid(target) and is_instance_valid(visual):
		visual.modulate = Color.WHITE
