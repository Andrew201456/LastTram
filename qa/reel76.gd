extends SceneTree
func _initialize():call_deferred("go")
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	for i in 60:
		for j in 3:g._process(1./60.)
		await RenderingServer.frame_post_draw
		var file=OS.get_environment("SHOTS")+"%03d.png"%i
		root.get_texture().get_image().save_png(file)
		if i%10==0:print("CAPTURE ",file)
	g.shutdown()
