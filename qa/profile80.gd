extends SceneTree
func _initialize():call_deferred("go")
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	seed(34567)
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.display.keyboard=true
	g._process(.016)
	g.start()
	g.fade=0.
	g.siege.title=0.
	g.arms.slot=0
	g.arms.reset()
	for i in 20:
		g.arms.update(1./60.,Vector2.ZERO,false)
		g.arms.animate(0.)
	var rid=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var modes=[2] if OS.get_environment("OLD") else [2,5]
	for mode in modes:
		g.files.opts.Graphics=mode
		g.options()
		var t=Time.get_ticks_usec()
		for i in 10:
			g._process(1./60.)
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_usec()
			print("PROFILE ",mode," ",i," ",(now-t)*.001," ",RenderingServer.viewport_get_measured_render_time_cpu(rid)," ",RenderingServer.viewport_get_measured_render_time_gpu(rid)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			t=now
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"Street"+str(mode)+".png")
	g.shutdown()
