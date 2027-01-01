# Titre: Contrôles tactiles
# Auteur: ClaudeAI

## Joystick à gauche, boutons à droite. Ajouté par game_logic si Settings.touch_controls est actif.
## Glisser le doigt depuis ATTACK ou SPELL permet de viser ; sinon la visée est automatique.
extends Control

const STICK_RADIUS := 80.0
const STICK_REST := Vector2(150, -150) ## Depuis le coin bas gauche.
const AIM_DEADZONE := 30.0
const MOVES := {&"move_west": Vector2.LEFT, &"move_east": Vector2.RIGHT, &"move_north": Vector2.UP, &"move_south": Vector2.DOWN}

## "pos" : depuis le coin bas droit (ou haut droit si "top"). "hold" : se répète tant que le doigt reste.
const BUTTONS := {
	&"melee_attack": {"pos": Vector2(-105, -125), "radius": 62.0, "label": "ATTACK", "hold": true},
	&"spell_attack": {"pos": Vector2(-240, -95), "radius": 50.0, "label": "SPELL", "hold": true},
	&"dash": {"pos": Vector2(-215, -210), "radius": 42.0, "label": "DASH"},
	&"parry": {"pos": Vector2(-90, -255), "radius": 42.0, "label": "PARRY"},
	&"next_spell": {"pos": Vector2(-315, -185), "radius": 34.0, "label": "NEXT"},
	&"interact": {"pos": Vector2(-215, -315), "radius": 42.0, "label": "USE", "context": true},
	&"pause": {"pos": Vector2(-50, 50), "radius": 32.0, "label": "II", "top": true},
}

var player: Node2D
var pause_menu: CanvasLayer

var _touches: Dictionary = {} ## index du doigt -> {action, start, frame}
var _stick_index: int = -1
var _stick_center: Vector2
var _stick_offset: Vector2
var _safe := Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().quit_on_go_back = false # Le bouton Retour d'Android ouvre la pause.
	PauseManager.pause_changed.connect(_on_pause_changed)
	get_viewport().size_changed.connect(_update_safe_area)
	_update_safe_area()
	_on_pause_changed(PauseManager.is_paused())


func _exit_tree() -> void:
	_release_all()
	Input.emulate_mouse_from_touch = true
	get_tree().quit_on_go_back = true


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if pause_menu == null: # Shop : retour au menu principal.
			PauseManager.clear()
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
		elif pause_menu.visible:
			pause_menu.close()
		else:
			_open_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED: # Appel, retour à l'accueil...
		_open_pause()


func _process(_delta: float) -> void:
	queue_redraw()


## Les menus ont besoin de la souris émulée, mais en jeu chaque appui donnerait un coup.
func _on_pause_changed(paused: bool) -> void:
	Input.emulate_mouse_from_touch = paused
	visible = not paused
	if paused:
		_release_all()


func _open_pause() -> void:
	if pause_menu != null and not PauseManager.is_paused():
		pause_menu.open()


## Zone sans encoche, en coordonnées de l'interface.
func _update_safe_area() -> void:
	_safe = get_viewport_rect()
	if not OS.has_feature("mobile"):
		return
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0 or window.y <= 0.0:
		return
	var ratio := _safe.size / window
	var area := Rect2(DisplayServer.get_display_safe_area())
	_safe = _safe.intersection(Rect2(area.position * ratio, area.size * ratio))


func _button_center(data: Dictionary) -> Vector2:
	return data.pos + Vector2(_safe.end.x, _safe.position.y if data.has("top") else _safe.end.y)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)


func _press(index: int, point: Vector2) -> void:
	for action in BUTTONS:
		var data: Dictionary = BUTTONS[action]
		if not _is_shown(data) or point.distance_to(_button_center(data)) > data.radius * 1.15:
			continue
		if action == &"pause":
			_open_pause()
			return
		_touches[index] = {"action": action, "start": point, "frame": Engine.get_physics_frames()}
		player.touch_actions[action] = data.has("hold")
		return
	if _stick_index == -1 and point.x < _safe.get_center().x:
		_stick_index = index
		_stick_center = point
		_move(Vector2.ZERO)


func _drag(index: int, point: Vector2) -> void:
	if index == _stick_index:
		_move((point - _stick_center).limit_length(STICK_RADIUS))
	elif _touches.has(index) and BUTTONS[_touches[index].action].has("hold"):
		var aim: Vector2 = point - _touches[index].start
		player.touch_aim = aim.normalized() if aim.length() > AIM_DEADZONE else Vector2.ZERO


func _release(index: int) -> void:
	if index == _stick_index:
		_stick_index = -1
		_move(Vector2.ZERO)
	elif _touches.has(index):
		var touch: Dictionary = _touches[index]
		_touches.erase(index)
		if not BUTTONS[touch.action].has("hold"):
			return
		player.touch_aim = Vector2.ZERO
		if touch.frame == Engine.get_physics_frames():
			player.touch_actions[touch.action] = false # Appui très bref : compte quand même une fois.
		else:
			player.touch_actions.erase(touch.action)


func _release_all() -> void:
	_stick_index = -1
	_move(Vector2.ZERO)
	_touches.clear()
	if is_instance_valid(player):
		player.touch_actions.clear()
		player.touch_aim = Vector2.ZERO


func _move(offset: Vector2) -> void:
	_stick_offset = offset
	for action in MOVES:
		var strength: float = maxf(0.0, offset.dot(MOVES[action]) / STICK_RADIUS)
		if strength > 0.0:
			Input.action_press(action, strength)
		else:
			Input.action_release(action)


func _draw() -> void:
	var center := _stick_center if _stick_index != -1 else Vector2(_safe.position.x, _safe.end.y) + STICK_REST
	draw_circle(center, STICK_RADIUS, Color(0, 0, 0, 0.25))
	draw_arc(center, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0, true)
	draw_circle(center + _stick_offset, 34.0, Color(1, 1, 1, 0.45))
	for action in BUTTONS:
		if _is_shown(BUTTONS[action]):
			_draw_button(action, BUTTONS[action])


## Les boutons "context" n'apparaissent que près d'un objet ou d'un marchand.
func _is_shown(data: Dictionary) -> bool:
	if data.has("top") and pause_menu == null:
		return false
	return not data.has("context") or player.nearest_interactable() != null


func _draw_button(action: StringName, data: Dictionary) -> void:
	var center := _button_center(data)
	var held := _touches.values().any(func(t): return t.action == action)
	draw_circle(center, data.radius, Color(1, 1, 1, 0.35) if held else Color(0, 0, 0, 0.35))
	draw_arc(center, data.radius, 0.0, TAU, 48, Color(1, 1, 1, 0.8 if _is_ready(action) else 0.2), 3.0, true)
	
	var text: String = data.label
	if action == &"dash":
		text += " %d" % player.current_dash
	elif action == &"spell_attack":
		var icon: Texture2D = player.spellList[player.current_spell].spellIcon
		if icon != null:
			var icon_size: Vector2 = icon.get_size() * (data.radius * 1.3 / maxf(icon.get_width(), icon.get_height()))
			draw_texture_rect(icon, Rect2(center - icon_size / 2.0, icon_size), false)
	var font := get_theme_default_font()
	var baseline := center + Vector2(-data.radius, 5)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, data.radius * 2.0, 16, 6, Color(0, 0, 0, 0.7))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, data.radius * 2.0, 16)


func _is_ready(action: StringName) -> bool:
	match action:
		&"melee_attack": return player.can_melee
		&"spell_attack":
			var spell: Spell = player.spellList[player.current_spell]
			return player.can_cast_spell and player.current_mana >= spell.spellProjectile.projectileCost * spell.spellManaCostMultiplier
		&"dash": return player.current_dash > 0
		&"parry": return player.can_parry
	return true
