extends SceneTree
var g
func _initialize():call_deferred("go")
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	g.arms.first=0.
	g.hero.position=Vector3(0,.01,13.76)
	g.hero.rotation=Vector3.ZERO
	g.eye.position=Vector3.UP*1.63
	g.eye.look_at(Vector3(0,1.14,10.31))
	g.fade=0.
	g.siege.title=0.
	g.arms.update(.25,Vector2.ZERO,false)
	g.arms.animate(0.)
	g.crowd[0].position=Vector3(-.03,0,10.64)
	g.spawn(Vector3(-1.36,0,11.02),true)
	g.spawn(Vector3(1.42,0,10.94),true)
	g.siege.pending-=2
	g.siege.count()
	for z in g.crowd:
		z.rotation.y=atan2(-z.position.x,13.76-z.position.z)
		for j in 35:
			z.clock+=.016
			z.pose(.016,[3.2,1.08,.88][z.model_id])
		z.actor.sync()
	print("STREET ",g.display.PANEL_REVISION)
	g.display.queue_redraw()
	for i in 3:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"Line07.png")
	print("STREET captured")
	g.shutdown()
