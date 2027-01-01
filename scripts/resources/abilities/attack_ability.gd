# Titre: Capacité d'attaque (classe de base)
# Auteur: ClaudeAI

## Pour créer une attaque : étendre cette classe et redéfinir _execute().
## Elle apparaît alors dans EnemyAttack > Abilities.
class_name AttackAbility
extends Resource

@export var startDelay: float = 0.0 ## Seconds before the ability starts.
@export var repeat: int = 1 ## How many times it is cast.
@export var repeatInterval: float = 0.5
@export var lockBoss: bool = true ## The boss stands still while casting.
@export var waitForEnd: bool = true ## false: the next ability starts at the same time.
@export var castSound: AudioStream

var shake_strength: float = 0.0
var shake_duration: float = 0.0
var shake_freeze: bool = false
var handles_shake: bool = false


func cast(boss, damage_multiplier: float) -> void:
	if lockBoss:
		boss.locks += 1
	if await wait(boss, startDelay):
		for i in repeat:
			if castSound != null:
				boss.sfx.stream = castSound
				boss.sfx.play()
			await _execute(boss, i, damage_multiplier)
			if not is_instance_valid(boss):
				return
			if not handles_shake:
				_shake()
			if i < repeat - 1 and not await wait(boss, repeatInterval):
				return
	if is_instance_valid(boss) and lockBoss:
		boss.locks -= 1


## À redéfinir. "iteration" va de 0 à repeat - 1.
func _execute(_boss, _iteration: int, _damage_multiplier: float) -> void:
	pass


func _shake() -> void:
	if shake_strength <= 0.0 or shake_duration <= 0.0:
		return
	Cinematic.shake(shake_strength, shake_duration)
	if shake_freeze:
		Cinematic.freeze_frame()


## Attend (en respectant la pause). Renvoie false si le boss est mort entre-temps.
func wait(boss, seconds: float) -> bool:
	if not is_instance_valid(boss):
		return false
	if seconds > 0.0:
		await boss.get_tree().create_timer(seconds, false).timeout
	return is_instance_valid(boss)
