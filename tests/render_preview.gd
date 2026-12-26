extends SceneTree

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("No rendered image.")
		quit(1)
		return
	var result := image.save_png("res://build/preview.png")
	print("Preview: ", result)
	quit(0 if result == OK else 1)
