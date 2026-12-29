# Titre: Boss
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

const AfterImage := preload("res://scripts/effects/after_image.gd")
const AttackMarker := preload("res://scripts/enemies/attack_marker.gd")
const CHASE_TIME := 3.0 ## Poursuite avant de pouvoir relancer la même attaque.


@onready var sprite = $Visual/Sprite
@onready var attackSpeed = $AttackSpeed
@onready var anim = $Animation
@onready var parts = $Visual/Parts
@onready var sfx = $SoundEffect

@export var bossRes: Boss
@export var current_attack: int = 0

@export var damageIndicator: PackedScene
@export var projectileScene: PackedScene

@export var player: Node2D

@onready var navAgent: NavigationAgent2D = $Nav

var current_health: int

var speed_factor: float = 1.0 # 0.5 = 50% speed, 0.25 = 25%, etc... Applied to movement when under status effects.


var can_attack: bool = true
var is_attacking: bool = false
var _winding_up: bool = false
var _dead: bool = false
var stun_time: float = 0.0
var locks: int = 0 ## Capacités en cours qui immobilisent le boss.
var minions: Array = []
var _casting: bool = false
var _last_attack: int = -1
var _chase_time: float = 0.0 ## Temps passé sans attaque disponible.
var _cooldowns: Dictionary = {} ## index d'attaque -> secondes restantes.
var _forced: int = -1 ## Enchaînement imposé par l'attaque précédente.


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	if not bossRes.isSubBoss:
		add_to_group(&"Bosses") # Barre de vie et musique.
	$Visual.scale *= bossRes.visualScale
	reload_sprite()
	current_health = bossRes.enemyHealth


func _physics_process(delta: float) -> void:
	for idx in _cooldowns:
		_cooldowns[idx] = maxf(0.0, _cooldowns[idx] - delta)
	
	if stun_time > 0.0 and current_health > 0:
		stun_time -= delta
		return
	
	# Health Check
	if _can_start_attack():
		var picked := _pick_attack()
		if picked >= 0:
			current_attack = picked
			_chase_time = 0.0
			attack()
		else:
			_chase_time += delta
	
	
	
	if current_health <= 0:
		die()
	
	if not is_attacking and not _winding_up and locks == 0:
		navigation()
	#else:
		#var dist_to_player = global_position.distance_to(player.global_position)
		#if dist_to_player <= (bossRes.range_to_keep - 10) or dist_to_player >= (bossRes.range_to_keep + 10):
		#navigation()
		#else:
		#	attack()
	if not _winding_up and locks == 0:
		look_at(player.global_position)


## On attend la fin de l'animation : la couper laisserait des sprites déformés.
func _can_start_attack() -> bool:
	return can_attack and not is_attacking and not _winding_up and not _casting and locks == 0


## Prochaine attaque à portée, dans l'ordre du pattern (-1 : aucune).
## Un saut ne relance pas la dernière attaque avant CHASE_TIME, pour éviter de tirer en boucle.
func _pick_attack() -> int:
	var distance := global_position.distance_to(player.global_position)
	var count := bossRes.bossPattern.size()
	if _forced >= 0:
		if distance <= _reach(bossRes.bossPattern[_forced]):
			return _forced
		if _chase_time < CHASE_TIME:
			return -1 # On se rapproche pour placer l'enchaînement.
		_forced = -1
	for offset in count:
		var idx := (current_attack + offset) % count
		if _cooldowns.get(idx, 0.0) > 0.0 or distance > _reach(bossRes.bossPattern[idx]):
			continue
		if offset > 0 and idx == _last_attack and _chase_time < CHASE_TIME:
			continue
		return idx
	return -1


func _next_attack() -> EnemyAttack:
	if _forced >= 0:
		return bossRes.bossPattern[_forced]
	var count := bossRes.bossPattern.size()
	for offset in count:
		var idx := (current_attack + offset) % count
		if _cooldowns.get(idx, 0.0) <= 0.0:
			return bossRes.bossPattern[idx]
	return bossRes.bossPattern[current_attack]


## Distance à laquelle le boss peut lancer l'attaque.
func _reach(attack_data: EnemyAttack) -> float:
	if attack_data.triggerRange > 0.0:
		return attack_data.triggerRange
	if not attack_data.abilities.is_empty():
		return 600.0
	if attack_data.attackMelee:
		return 100.0
	return attack_data.rangedDistance


func navigation(): # Navigation AI
	if not player:
		return
	
	# Attaque à distance à venir : inutile d'approcher plus que sa portée.
	var next := _next_attack()
	var is_melee := next.attackMelee and next.abilities.is_empty()
	if not is_melee and global_position.distance_to(player.global_position) <= _reach(next) - 10.0:
		velocity = Vector2.ZERO
		return
	
#if bossRes.enemyType == 0 or global_position.distance_to(player.global_position) > bossRes.range_to_keep:
	navAgent.target_position = player.global_position
	#else:
	#	var away_dir := player.global_position.direction_to(global_position)
	#	var desired_spot := player.global_position + away_dir * bossRes.range_to_keep
	#	navAgent.target_position = desired_spot
	
	if navAgent.is_navigation_finished() or global_position.distance_to(player.global_position) <= $Col.shape.radius + 25.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * bossRes.enemySpeed * speed_factor
	move_and_slide()


func attack():
	if not _can_start_attack():
		return
	var c_attack = bossRes.bossPattern[current_attack]
	var anim_name: String = bossRes.patternAnims[current_attack] if current_attack < bossRes.patternAnims.size() else ""
	var used: int = current_attack
	_last_attack = used
	_forced = -1
	current_attack = (current_attack + 1) % len(bossRes.bossPattern)
	can_attack = false
	
	if not c_attack.attackMelee or not c_attack.abilities.is_empty():
		_start_trail(c_attack, anim_name)
	
	if not c_attack.abilities.is_empty():
		await _cast_abilities(c_attack, anim_name)
	elif c_attack.attackMelee:
		await _melee_attack(c_attack, anim_name)
	else:
		if anim.has_animation(anim_name):
			is_attacking = true
			anim.play(anim_name)
		if c_attack.attackRanged:
			shoot(c_attack.rangedProjectile, global_rotation)
	_cooldowns[used] = c_attack.cooldown # Compté à partir de la fin de l'attaque.
	if c_attack.followUp >= 0 and c_attack.followUp < bossRes.bossPattern.size():
		_forced = c_attack.followUp
	if c_attack.attackDelay > 0.0:
		attackSpeed.start(c_attack.attackDelay)
	else: # Un Timer refuse une durée nulle.
		can_attack = true


func shoot(data: Projectile, angle: float) -> void:
	var projectile = projectileScene.instantiate()
	projectile.Spell = data
	projectile.enemySpell = true
	projectile.shooter = self
	get_parent().get_parent().add_child(projectile) # Hors de "Enemies" : ne compte pas dans la vague.
	projectile.global_position = global_position
	projectile.rotation = angle


func _cast_abilities(c_attack: EnemyAttack, anim_name: String) -> void:
	_casting = true
	if anim.has_animation(anim_name):
		is_attacking = true
		anim.play(anim_name)
	for ability in c_attack.abilities:
		if ability == null:
			continue
		if ability.waitForEnd:
			await ability.cast(self, c_attack.damageMultiplier)
		else:
			ability.cast(self, c_attack.damageMultiplier)
	_casting = false


func _start_trail(c_attack: EnemyAttack, anim_name: String) -> void:
	var sprites: Array = []
	for i in parts.get_child_count():
		if c_attack.trailParts & (1 << i):
			sprites.append(parts.get_child(i))
	var duration := c_attack.trailDuration
	if duration <= 0.0 and anim.has_animation(anim_name):
		duration = anim.get_animation(anim_name).length
	AfterImage.start(self, sprites, maxf(duration, 0.2), c_attack.trailColor, get_parent().get_parent())


## Annonce la zone, puis frappe exactement cette zone.
func _melee_attack(c_attack: EnemyAttack, anim_name: String) -> void:
	_winding_up = true # Le boss ne bouge et ne tourne plus : on peut esquiver.
	
	# Trajet du coup, lu dans l'animation (position de départ -> bras tendu).
	if not anim.has_animation(anim_name):
		push_warning("Attaque de mêlée sans animation : ignorée.")
		_winding_up = false
		return
	var animation: Animation = anim.get_animation(anim_name)
	var track := animation.find_track(^"AttackZone/Col:position", Animation.TYPE_VALUE)
	var keys := animation.track_get_key_count(track) if track >= 0 else 0
	# Sans trajet dans l'animation : la zone est placée sur meleePos (ou sur la zone d'attaque).
	var from: Vector2 = c_attack.meleePos
	if from == Vector2.ZERO:
		from = $AttackZone/Col.position
	var to := from
	var hit_delay := 0.15
	if keys > 0:
		from = animation.track_get_key_value(track, 0)
		to = from
	if keys > 1:
		to = animation.track_get_key_value(track, 1)
		hit_delay = animation.track_get_key_time(track, 1)
	
	var marker := AttackMarker.new()
	marker.from = from
	marker.to = to
	marker.radius = c_attack.meleeRadius
	marker.z_index = 1 # Au-dessus du boss, sinon la zone est cachée.
	add_child(marker)
	marker.create_tween().tween_property(marker, "progress", 1.0, c_attack.windup + hit_delay)
	_tint(Color(1.0, 0.55, 0.55))
	
	await get_tree().create_timer(c_attack.windup, false).timeout
	_tint(Color.WHITE) 
	is_attacking = true
	anim.play(anim_name)
	_start_trail(c_attack, anim_name)
	_play_random(c_attack.attackSoundMiss)
	
	await get_tree().create_timer(hit_delay, false).timeout
	var body: CollisionShape2D = player.get_node("Collider")
	if marker.touches(body.global_position, body.shape.radius):
		if player.damage(c_attack.meleeDamage):
			if player.thorns > 0:
				damage(player.thorns)
			_play_random(c_attack.attackSoundHit)
	marker.queue_free()
	_winding_up = false


func _tint(color: Color) -> void:
	$Visual/Sprite.modulate = color
	parts.modulate = color


func _play_random(sounds: Array) -> void:
	if sounds.is_empty():
		return
	sfx.stream = sounds.pick_random()
	sfx.play()


func reload_sprite():
	sprite.set_texture(bossRes.enemySprite)
	var sprite_parts = parts.get_children()
	for idx in len(bossRes.parts):
		sprite_parts[idx].set_texture(bossRes.parts[idx])


func show_damage(amount, critical = false):
	var dmg_display = damageIndicator.instantiate()
	get_parent().add_child(dmg_display)
	if critical == true:
		dmg_display.self_modulate(Color(0.78, 0.0, 0.0, 1.0))
	dmg_display.global_position = global_position
	dmg_display.display_nb = amount
	dmg_display.reload_display()


func damage(amount, element: StringName = &"physical", critical = false):
	var adjusted: int = amount
	if element in bossRes.weakElements:
		adjusted = ceili(float(amount) * 1.25)
	elif element in bossRes.resistantElements:
		adjusted = floori(float(amount) * 0.75)
	current_health -= adjusted
	show_damage(adjusted, critical)
	HitFlash.flash([sprite] + parts.get_children())


func stun(duration: float) -> void:
	stun_time = duration * 0.5 # Les boss résistent mieux.
	HitFlash.flash([sprite] + parts.get_children(), Color.YELLOW)


func die():
	if _dead:
		return
	_dead = true
	Achievements.increment_stat(&"kills")
	player.on_kill()
	player.add_xp(bossRes.enemyXp)
	player.add_coins(randi_range(bossRes.enemyCoinMin, bossRes.enemyCoinMax))
	if not bossRes.isSubBoss:
		player.boss_reward(bossRes, global_position)
	queue_free()


func _on_attack_speed_timeout() -> void:
	can_attack = true


func _on_animation_animation_finished(anim_name: StringName) -> void:
	if "attack_" in anim_name:
		is_attacking = false
