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
	await snap("Title")
	for i in 135:g._process(1./60.)
	await snap("Approach")
	if OS.get_environment("BEFORE"):g.shutdown();return
	g.start()
	g.arms.first=0.
	g.fade=0.
	g.siege.title=0.
	g.arms.update(.016,Vector2.ZERO,false)
	g.arms.animate(0.)
	g.arms.shoot()
	g.arms.update(.016,Vector2.ZERO,false)
	g.arms.animate(0.)
	await snap("Fire")
	print("Muzzle ",g.optic.lens.unproject_position(g.arms.flare.global_position))
	for i in 60:g.arms.update(1./60.,Vector2.ZERO,false)
	g.arms.reload()
	for i in 34:g.arms.update(1./60.,Vector2.ZERO,false)
	g.arms.animate(0.)
	await snap("Shell")
	g.arms.reset()
	g.arms.slot=0
	g.arms.select_rig()
	g.arms.loaded[0]=5
	g.arms.reload()
	for i in 96:g.arms.update(1./60.,Vector2.ZERO,false)
	g.arms.animate(0.)
	await snap("Magazine")
	g.shutdown()
