# Titre: Ressource Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CPUParticles2D


func _ready() -> void:
	emitting = true


func _process(_delta: float) -> void:
	pass


func _on_finished() -> void:
	#queue_free()
	pass
