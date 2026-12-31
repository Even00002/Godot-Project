# Titre: Enemy Network Sync
# Auteur: ClaudeAI

extends Node

const SEND_INTERVAL := 0.1

var _elapsed := 0.0

func _process(delta: float) -> void:
	if multiplayer.get_unique_id() != 1:
		return
	_elapsed += delta
	if _elapsed < SEND_INTERVAL:
		return
	_elapsed = 0.0
	var enemy := get_parent() as CharacterBody2D
	_sync_state.rpc(enemy.global_position, enemy.velocity, enemy.current_health)


@rpc("authority", "call_local", "unreliable")
func _sync_state(position: Vector2, velocity: Vector2, health: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 and multiplayer.get_remote_sender_id() != 0:
		return
	var enemy := get_parent() as CharacterBody2D
	enemy.global_position = position
	enemy.velocity = velocity
	enemy.current_health = health
