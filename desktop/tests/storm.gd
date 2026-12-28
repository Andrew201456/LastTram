extends SceneTree
var g
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(ok,label):
	if ok:passed+=1
	else:failed+=1
	print(("PASS " if ok else "FAIL "),label)
func ticks(n):
	for i in n:await physics_frame
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.files.commands=g.files.BINDS.duplicate()
	g.start()
	await ticks(6)
	var e=g.crowd[0]
	verify(e.capture.clips.size()==7,"CMU bank")
	verify(e.mid_detail and e.body.mesh.get_blend_shape_count()==4,"distance rig")
	verify(g.arms.left.get_bone_count()==22 and g.arms.right.get_bone_count()==22,"hand rig mapping")
	g.keys[KEY_W]=true
	g.keys[KEY_SHIFT]=true
	await ticks(28)
	g.keys[KEY_CTRL]=true
	await ticks(4)
	verify(g.slide>.37 and g.hero.velocity.length()>6.2,"sprint to slide")
	g.keys.clear()
	await ticks(10)
	verify(g.slide==0. and !g.low,"slide release")
	g.set_physics_process(false)
	g.set_process(false)
	g.arms.undo_render()
	var a=g.arms
	a.switch_to(0)
	for i in 24:a.update(1./60.,Vector2.ZERO,false)
	a.loaded[0]=0
	var reserve=a.pockets[0]
	a.reload()
	var pull=0.
	var rack=0.
	for i in 124:
		a.update(1./60.,Vector2.ZERO,false)
		pull=maxf(pull,-a.mags[0].position.y)
		rack=maxf(rack,a.bolts[0].position.z)
	verify(pull>.18 and rack>.049 and a.mags[0].position.length()<.001,"magazine leaves, seats, bolt cycles")
	verify(a.loaded[0]==30 and a.pockets[0]==reserve-30,"single refill")
	e.physics_pose()
	e.position=g.hero.position+Vector3(0,0,-1.3)
	e.pose(1./60.,1.)
	verify(!e.mid_detail and e.body.mesh.get_blend_shape_count()==4,"near rig restored")
	var all_ok=true
	var plants=0
	for k in 8:
		var actor=g.spawn(Vector3(0,0,9),true,k)
		for frame in 132:
			actor.position.z+=actor.pace/60.
			actor.clock+=1./60.
			actor.pose(1./60.,actor.pace)
			if actor.capture.planted:plants+=1
			for i in 19:all_ok=all_ok and actor.bones.get_bone_pose(i).is_finite()
		actor.swing=.37
		actor.pose(1./60.,.0)
		all_ok=all_ok and actor.bones.get_bone_global_pose(12).origin.z>.32
	verify(all_ok,"eight rigs finite and right arm attacks forward")
	verify(plants>9,"stance locks active")
	g.effects.hit(Vector3.ZERO,Vector3.UP,false)
	g.effects.hit(Vector3.ZERO,Vector3.UP,true)
	verify(g.effects.marks.size()==2,"impact decals")
	print("Storm ",passed," passed, ",failed," failed")
	g.shutdown()
