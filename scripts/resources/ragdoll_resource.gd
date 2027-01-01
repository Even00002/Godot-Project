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
@export_group("Ground Decal")
@export var decalTexture: Texture = preload("res://assets/textures/utils/blood_decal.png")
@export_color_no_alpha var decalColor: Color = Color.WHITE ## White uses the ragdoll tint.
@export_range(0.05, 2.0, 0.01) var decalInterval: float = 0.18
@export_range(0.01, 0.5, 0.01) var decalMinScale: float = 0.06
@export_range(0.01, 0.5, 0.01) var decalMaxScale: float = 0.14
