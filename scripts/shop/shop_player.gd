# Titre: Joueur du shop
# Auteur: ClaudeAI

extends CharacterBody2D

const INTERACT_RANGE := 95.0

var touch_move := Vector2.ZERO
var touch_interact := false

@onready var prompt: Label = $Prompt


func _physics_process(_delta: float) -> void:
	look_at(get_global_mouse_position())
	var direction := Input.get_vector("move_west", "move_east", "move_north", "move_south")
	if touch_move != Vector2.ZERO:
		direction = touch_move
	velocity = direction * 180.0
	move_and_slide()
	var target := nearest_interactable()
	prompt.text = "E - " + target.prompt if target != null else ""
	prompt.visible = target != null
	var can_interact := not DialogueManager.is_recently_closed()
	if can_interact and (Input.is_action_just_pressed("interact") or touch_interact):
		touch_interact = false
		if target != null:
			target.interact()
	elif touch_interact and not can_interact:
		touch_interact = false


func nearest_interactable() -> Node:
	var best: Node = null
	var best_distance := INTERACT_RANGE
	for node in get_tree().get_nodes_in_group(&"ShopInteractable"):
		if not is_instance_valid(node):
			continue
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best
