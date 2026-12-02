extends Label


var display_nb: int


func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	pass


func reload_display():
	set_text(str(display_nb))


func fade(duration: float = 0.75) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, duration)
	await tween.finished
	queue_free()


func _despawn() -> void:
	fade()
