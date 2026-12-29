# Titre: Trader Resource
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name TraderMerchant
extends Resource

@export var merchantName: String
@export var merchantTexture: Texture
@export var weight: float = 1.0
@export var greetings: Array[String] = [] ## One is picked at random on the first interaction.
@export var offerFolders: Array[String] = []
