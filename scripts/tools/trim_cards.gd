# Titre: Trim Cards
# Auteur: ClaudeAI
# Raison: Raphaël je t'en supplie, trim tes textures,
# je galère à utiliser des énormes textures de 2400px/2400px
# avec une énorme bordure transparente...

@tool
extends EditorScript

const FOLDER := "res://assets/textures/ui/card_arts/" ## Dossier des cartes (à adapter).
## true : toutes les images sont rognées avec le MÊME rectangle (elles restent alignées).
## false : chaque image est rognée séparément (tailles finales potentiellement différentes).
const SAME_CROP_FOR_ALL := true


func _run() -> void:
	var items: Dictionary = {} # chemin -> {img, used}
	var union := Rect2i()
	var first := true
	
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension().to_lower() != "png":
			continue
		var path := FOLDER + file
		var img := Image.load_from_file(path)
		var used := img.get_used_rect()
		if used.size == Vector2i.ZERO:
			push_warning("%s est entièrement transparente, ignorée." % file)
			continue
		items[path] = {"img": img, "used": used}
		union = used if first else union.merge(used)
		first = false
	
	for path in items:
		var img: Image = items[path].img
		var rect: Rect2i = union if SAME_CROP_FOR_ALL else items[path].used
		if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(rect):
			push_warning("%s n'a pas la même taille que les autres, ignorée." % path)
			continue
		img.get_region(rect).save_png(path)
		print("%s : %s -> %s" % [path, img.get_size(), rect.size])
	
	EditorInterface.get_resource_filesystem().scan() # Force la réimportation.
