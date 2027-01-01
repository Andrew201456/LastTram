extends SceneTree
var g
var a
func _initialize():call_deferred("go")
func snap(label):
	g.display.queue_redraw()
	for i in 2:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+label+".png")
	print("CAPTURE ",label," pos=",a.position," muzzle=",a.view.point(a.view.MUZZLE))
func frames(n):
	for i in n:
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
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
	g.start()
	g.fade=0.
	g.siege.title=0.
	a=g.arms
	for slot in [2,0,1,3]:
		a.slot=slot
		a.reset()
		g.keys.clear()
		frames(20)
		await snap("Carry"+str(slot))
		if slot==0:
			g.keys[g.files.commands.Aim]=true
			frames(24)
			await snap("Aim"+str(slot))
			g.keys.clear()
			frames(16)
		a.loaded[slot]=a.GUNS[slot].capacity-2
		a.reload()
		var step=a.total_reload/120.
		for i in 120:
			a.update(step,Vector2.ZERO,false)
			a.animate(0.)
			if (i==40 and slot in [2,0]) or (i==60 and slot==1):await snap("Load"+str(slot)+"-"+str(i))
	g.shutdown()
