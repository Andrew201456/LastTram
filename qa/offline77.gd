extends SceneTree
func _initialize():call_deferred("go")
func go():
	if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_process(false)
	g.set_physics_process(false)
	var a=g.arms
	if a.slot_count()!=3:quit(1);return
	for slot in [0,1,2,3]:
		g.command(["Rifle","Pistol","Shotgun","Carbine"][slot])
		for i in 35:
			a.update(1./60.,Vector2.ZERO,false)
			a.animate(0.)
		if a.slot!=[2,1,2,2][slot] or !a.view.visible:quit(1);return
		print("PASS offline ",slot)
	var d=g.files.record(g)
	d.weapon[0]=3
	g.snapshot=d
	g.start(true)
	if a.slot!=2 or !a.shotgun.visible:quit(1);return
	print("PASS offline fallback")
	g.shutdown()
