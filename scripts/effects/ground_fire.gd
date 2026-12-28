class_name GroundFire
extends Node2D

var radius: float = 48.0
var duration: float = 2.5
var damage_per_tick: int = 2
var tick_interval: float = 0.5
var _elapsed: float = 0.0
var _tick: float = 0.0

func _process(delta: float) -> void:
	_elapsed += delta
	_tick += delta
	if _tick >= tick_interval:
		_tick = 0.0
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) <= radius:
				enemy.damage(damage_per_tick)
	if _elapsed >= duration:
		queue_free()
