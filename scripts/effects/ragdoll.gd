extends RigidBody2D

@export var currentRagdoll: Ragdoll

@onready var despawnTimer = $DespawnTimer
@onready var ragdollSprite = $Sprite2D
@onready var ragdollCol = $CollisionShape2D

func _ready() -> void:
	despawnTimer.connect("timeout", despawn)
	ragdollSprite.texture = currentRagdoll.ragdollTextures[randi_range(0, (len(currentRagdoll.ragdollTextures) - 1))]
	var ragdoll_scale = randf_range(currentRagdoll.ragdollMinScale, currentRagdoll.ragdollMaxScale)
	ragdollSprite.scale.x = ragdollSprite.scale.x * ragdoll_scale
	ragdollSprite.scale.y = ragdollSprite.scale.y * ragdoll_scale
	ragdollCol.shape.radius = ragdollCol.shape.radius * ragdoll_scale
	ragdollSprite.self_modulate(currentRagdoll.ragdollTint)
	mass = randf_range(currentRagdoll.ragdollMinWeight, currentRagdoll.ragdollMaxWeight)


func _process(_delta: float) -> void:
	pass


func despawn():
	queue_free()
