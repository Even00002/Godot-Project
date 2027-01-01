extends Node

var presence := DiscordRichPresence.new()

func _ready() -> void:
	# Application ID
	presence.app_id = "1587965946104913991"
	add_child(presence)
	
	set_main_menu()

# Fonction pour changer le statut pednatn le jeu.
func update_status(details_text: String, state_text: String = "") -> void:
	var activity := {
		"details": details_text,
		"state": state_text,
		"timestamps": {
			"start": int(Time.get_unix_time_from_system()) # Affiche le temps de jeu
		},
	}
	presence.set_activity(activity)


func set_main_menu() -> void:
	update_status("In main menu", "Waiting")


func set_shop() -> void:
	update_status(_mode_details(), "At the tavern")


func set_changing_clothes() -> void:
	update_status(_mode_details(), "Changing clothes")


func set_preparing() -> void:
	update_status(_mode_details(), "Preparing for battle")


func set_fighting(current_wave: int) -> void:
	update_status(_mode_details(), "Fighting infected hordes - Wave %d" %current_wave)


func set_boss(boss_name: String) -> void:
	update_status(_mode_details(), "Fighting %s" % boss_name)


func set_game_over() -> void:
	update_status(_mode_details(), "Resting in peace (and in pieces)")


func _mode_details() -> String:
	if not LANNetwork.network_active:
		return "Singleplayer"
	var count := LANNetwork.peer_names.size()
	return "Multiplayer with %d %s" % [count, "player" if count == 1 else "players"]
