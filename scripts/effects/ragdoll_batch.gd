extends Node2D

const CHUNK_SIZE := 128

var _batches: Dictionary = {}
var _scene_id := 0


func add_sprite(texture: Texture2D, xform: Transform2D, modulate: Color, self_modulate: Color) -> bool:
	if texture == null:
		return false
	var scene := get_tree().current_scene
	if scene == null:
		return false
	if _scene_id != scene.get_instance_id():
		_scene_id = scene.get_instance_id()
		_batches.clear()

	# Si la texture n'a pas de resource_path (ex: texture générée), fallback sur son RID
	var key: Variant = texture.resource_path if not texture.resource_path.is_empty() else texture.get_rid()
	var batch: MultiMeshInstance2D = _batches.get(key)
	if batch == null or not is_instance_valid(batch):
		batch = _create_batch(texture, scene)
		_batches[key] = batch

	var multimesh := batch.multimesh
	var index := multimesh.visible_instance_count

	# Agrandissement par palier sans perdre les données existantes
	if index >= multimesh.instance_count:
		var old_buffer := multimesh.buffer
		multimesh.instance_count += CHUNK_SIZE
		if not old_buffer.is_empty():
			var new_buffer := multimesh.buffer
			for i in old_buffer.size():
				new_buffer[i] = old_buffer[i]
			multimesh.buffer = new_buffer

	var local_transform := batch.global_transform.affine_inverse() * xform
	multimesh.set_instance_transform_2d(index, local_transform)
	multimesh.set_instance_color(index, modulate * self_modulate)
	multimesh.visible_instance_count = index + 1
	return true


func _create_batch(texture: Texture2D, scene: Node) -> MultiMeshInstance2D:
	var batch := MultiMeshInstance2D.new()
	var label := texture.resource_path.get_file().get_basename() if not texture.resource_path.is_empty() else str(texture.get_rid().get_id())
	batch.name = "RagdollBatch_" + label
	batch.texture = texture
	batch.z_index = -2
	batch.process_mode = Node.PROCESS_MODE_DISABLED

	var mesh := QuadMesh.new()
	mesh.size = Vector2(texture.get_width(), -texture.get_height())

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = false
	multimesh.mesh = mesh
	multimesh.instance_count = CHUNK_SIZE
	multimesh.visible_instance_count = 0

	batch.multimesh = multimesh
	scene.add_child(batch)
	batch.top_level = true
	batch.global_transform = Transform2D.IDENTITY
	return batch
