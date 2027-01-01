extends SceneTree
var g
var a
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func frames(n):
	for i in n:
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	a=g.arms
	var mat=g.stage[0].footing.material_override
	var prev=mat.get_shader_parameter("left_sole")
	for i in 28:g._process(1./60.)
	var curr=mat.get_shader_parameter("left_sole")
	verify(g.stage[0].footing.visible and prev!=curr and curr!=mat.get_shader_parameter("right_sole"),"independent moving foot shadows")
	g.start()
	verify(g.sfx.effort.get_length()>.1,"effort sample")
	for slot in [1,3,0,2]:
		g.command(["Rifle","Pistol","Shotgun","Carbine"][slot])
		frames(30)
		verify(a.slot==slot and [a.akm,a.sidearm,a.shotgun,a.carbine].filter(func(r):return r.visible)==[a.view],"switch "+str(slot))
		if slot in [1,3]:
			g.keys[g.files.commands.Aim]=true
			frames(25)
			verify(a.weight>.98 and a.view.active in ["Shoot","allanims"],"sights "+str(slot))
			g.keys.clear()
			var count=a.loaded[slot]
			g.command("Fire")
			frames(20)
			verify(a.loaded[slot]==count-1,"fire "+str(slot))
			g.command("Reload")
			frames(21)
			verify(a.view.active in ["Reload","allanims"] and a.timer>0.,"native reload "+str(slot))
			frames(160)
			verify(a.loaded[slot]==count,"mag refilled "+str(slot))
			if slot==3:
				a.loaded[slot]=0
				g.command("Reload")
				frames(40)
				verify(a.view.time>2.3,"empty bolt cycle")
				frames(170)
				var d=g.files.record(g)
				verify(g.files.valid(g,d) and d.carbine==[30,a.pockets[3]],"new save")
				d.erase("carbine")
				d.weapon[0]=1
				verify(g.files.valid(g,d),"old save")
		g.command("Strike")
		frames(14)
		verify(a.kick>0. and a.blows==0,"windup "+str(slot))
		frames(12)
		verify(a.blows==1,"first strike "+str(slot))
		frames(35)
		verify(a.blows==2,"second strike "+str(slot))
		frames(39)
		verify(a.kick==0. and a.blows==2,"returns to ready "+str(slot))
	g.files.opts.Intensity=100
	var z=g.crowd[0]
	z.position=g.hero.position+g.eye.global_basis.z*1.6
	g.dread.wait=0.
	g.dread.tick(g,.1)
	verify(g.dread.level>0. and g.dread.previous==2,"rear proximity")
	g.files.opts.Intensity=0
	g.dread.tick(g,.1)
	verify(g.dread.level==0. and g.dread.dip==0.,"intensity off")
	print("Field ",passed," passed ",failed," failed")
	g.shutdown()
