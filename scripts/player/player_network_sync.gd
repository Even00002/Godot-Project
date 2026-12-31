# Titre: Player Network Sync
# Auteur: ClaudeAI

extends Node

const SEND_INTERVAL := 0.1

var _elapsed := 0.0

func _process(delta: float) -> void:
	if get_multiplayer_authority() != multiplayer.get_unique_id():
		return
	_elapsed += delta
	if _elapsed < SEND_INTERVAL:
		return
	_elapsed = 0.0
	var player := get_parent() as CharacterBody2D
	_sync_state.rpc(player.position, player.velocity, player.current_health)


@rpc("any_peer", "unreliable")
func _sync_state(position: Vector2, velocity: Vector2, health: float) -> void:
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	var player := get_parent() as CharacterBody2D
	player.position = position
	player.velocity = velocity
	player.current_health = health
