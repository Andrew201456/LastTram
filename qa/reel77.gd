extends SceneTree
func _initialize():call_deferred("go")
func go():
	if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.display.keyboard=true
	g.start()
	g.fade=0.
	g.siege.title=0.
	g.arms.slot=3
	g.arms.reset()
	for i in 117:
		if i%12==0:print("VIDEO ",i)
		match i:
			7:g.command("Strike")
			49:g.keys[g.files.commands.Aim]=true
			62:g.keys[g.files.commands.Fire]=true
			70:g.keys.clear()
			75:g.command("Pistol")
			93,103:g.command("Fire")
		await process_frame
	quit()
