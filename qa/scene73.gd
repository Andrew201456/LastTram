extends SceneTree
var g
func _initialize():call_deferred("go")
func snap(label,n=3):
	var t=Time.get_ticks_msec()
	g.display.queue_redraw()
	for i in n:await RenderingServer.frame_post_draw
	var ms=Time.get_ticks_msec()-t
	var img=root.get_texture().get_image()
	print("BENCH ",label," size ",img.get_size()," elapsed_ms ",ms," frames ",n," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," memory ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)," vm ",g.optic.target.size)
	img.save_png(OS.get_environment("SHOTS")+label+".png")
func go():
	seed(731)
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.files.opts.Graphics=1
	g.files.opts.Fullscreen=0
	g.files.opts.Lighting=0
	g.options(true)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	g.fade=0.
	g.siege.title=0.
	g.hero.position=Vector3(0,0,14.1)
	g.hero.rotation=Vector3.ZERO
	g.eye.position=Vector3.UP*1.63
	g.eye.look_at(Vector3(-.2,.15,-7))
	g.weather.drops.global_position=g.eye.global_position+Vector3.UP*6.
	g.spawn(Vector3(-1.6,0,8.1),true,1)
	var a=g.arms
	a.first=0.
	a.slot=0
	a.select_rig()
	a.update(.25,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Rifle")
	a.loaded[0]=17
	a.reload()
	a.update(.45,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Exchange",2)
	a.update(1.34,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Insert",2)
	a.update(1.,Vector2.ZERO,false)
	a.animate(0.)
	a.slot=2
	a.select_rig()
	a.update(.25,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Shotgun",2)
	a.loaded[2]=5
	a.reload()
	a.update(.43,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Tube",2)
	a.update(1.,Vector2.ZERO,false)
	a.animate(0.)
	await snap("Warm",3)
	a.visible=false
	await snap("World",3)
	g.street.visible=false
	await snap("Actors",3)
	g.street.visible=true
	g.state("Settings")
	await snap("Settings",2)
	g.shutdown()
