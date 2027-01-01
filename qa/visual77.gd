extends SceneTree
var g
func _initialize():call_deferred("go")
func snap(label):
	g.display.queue_redraw()
	for i in 2:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+label+".png")
	print("CAPTURE ",label," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.display.keyboard=true
	g._process(.016)
	if OS.get_environment("TITLE"):
		await snap("Title")
		for i in 114:g._process(1./60.)
		await snap("Approach")
	g.start()
	g.fade=0.
	g.siege.title=0.
	for slot in [3,1]:
		var a=g.arms
		a.reset()
		a.slot=slot
		a.select_rig()
		a.first=0.
		g.keys.clear()
		for i in 15:a.update(.016,Vector2.ZERO,false)
		a.animate(0.)
		await snap("Carry"+str(slot))
		g.keys[g.files.commands.Aim]=true
		for i in 18:a.update(.016,Vector2.ZERO,false)
		a.animate(0.)
		await snap("Aim"+str(slot))
		g.keys.clear()
		a.loaded[slot]=4
		a.reload()
		for i in 61:a.update(a.total_reload/120.,Vector2.ZERO,false)
		a.animate(0.)
		await snap("Load"+str(slot))
		if slot==3:
			for i in 70:a.update(a.total_reload/120.,Vector2.ZERO,false)
			a.melee()
			for i in 20:a.update(1./60.,Vector2.ZERO,false)
			a.animate(0.)
			await snap("Strike")
	g.shutdown()
