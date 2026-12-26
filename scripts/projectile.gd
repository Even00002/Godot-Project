# Titre: Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

extends Area2D

@onready var projSprite = $Sprite


@export var Spell: Projectile # The projectile resource.

var enemySpell = false # Is the projectile cast by the player or an enemy ?


func _ready() -> void:
	if Spell.trailEnable:
		add_trail(Spell.trailParticles.instantiate())
	
	projSprite.texture = Spell.projectileSprite


func _process(delta: float) -> void:
	position += transform.x * Spell.projectileSpeed * delta


func proj_impact():
	if Spell.projectileEffect != null:
		var impact = Spell.projectileEffect.instantiate()
		get_parent().add_child(impact)
		impact.global_position = global_position
		impact.explode()
		queue_free()


# Add a trail of particle behind the projectile.
func add_trail(trail):
	add_child(trail)
	trail.global_position = global_position


func _on_body_hit(body: Node2D) -> void:
	if enemySpell:
		if body.is_in_group("Player"):
			body.damage(Spell.projectileDamage)
			queue_free()
	else:
		if body.is_in_group("Enemies"):
			body.damage(Spell.projectileDamage)
			queue_free()
	call_deferred("proj_impact")
