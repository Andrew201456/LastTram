extends SceneTree
var g
func _initialize():call_deferred("go")
func snap(label):
	g.display.queue_redraw()
	g.street.pools.elapsed=1.
	g.street.pools.wait=0.
	g.street.pools.refresh(.05,g.eye)
	if g.weather.has_method("meter"):
		for i in 45:g.weather.meter(.033,g.eye,g.wind_mix,g.street.fires)
	for i in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+label+".png")
	print("CAPTURE ",label," ",g.eye.global_position," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	seed(8090)
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.display.keyboard=true
	g._process(.016)
	g.fade=0.
	g.files.opts.Graphics=2
	g.files.opts.Lighting=2
	g.options()
	await snap("title")
	g.start()
	g.fade=0.
	g.siege.title=0.
	var a=g.arms
	a.slot=0
	a.reset()
	g.keys.clear()
	for i in 30:
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
	g.weather.update(.016,g.eye,true)
	await snap("street")
	for arr in [["fire",-2.5,9.7,-.19,.47,2],["night",0.,14.1,-.12,0.,0],["cross",1.3,-10.,-.065,-1.34,1],["sky",0.,-27.,.112,0.,2]]:
		g.hero.position=Vector3(arr[1],.025,arr[2])
		g.hero.rotation=Vector3.ZERO
		g.eye.rotation=Vector3(arr[3],arr[4],0.)
		g.files.opts.Lighting=arr[5]
		g.options()
		g.weather.update(.016,g.eye,true)
		await snap(arr[0])
	g.shutdown()
