class_name Ragdoll
extends Resource

@export var ragdollTextures: Array[Texture]
@export_group("Randoms")
@export var ragdollTint: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var ragdollAmount: int = 1 ## The average ragdoll amount
@export var ragdollAmountVariation: int = 0 ## The variation in ragdoll amount
@export var ragdollMinScale: float = 0.5
@export var ragdollMaxScale: float = 0.7
@export var ragdollMinWeight: float = 1
@export var ragdollMaxWeight: float = 1
