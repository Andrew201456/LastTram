extends SceneTree
var g
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func frames(n):
	for k in n:await physics_frame
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	var a=g.arms
	await frames(5)
	var e=g.crowd[0]
	e.position=Vector3(0,0,10)
	e.rotation.y=0.
	e.hp=100.
	e.pose(.016,1.)
	e.reset_motion()
	await frames(3)
	var hand=e.regions.areas[8]
	var face=e.regions.areas[4].get_child(0).global_position
	var ray=(face-g.eye.global_position).normalized()
	var at=hand.get_child(0).global_position
	hand.global_position+=face-ray*.33-at
	await frames(2)
	var r=a.trace_shot(ray*10.)
	verify(r and r.collider==hand,"hand in front of face absorbs round")
	hand.position=Vector3.ZERO
	await frames(2)
	var leg=e.regions.areas[17].get_child(0).global_position
	g.eye.look_at(leg)
	a.first=0.
	a.shoot()
	verify(e.hp<100. and e.injured==17 and e.hitstop>0. and g.indicator>0.,"leg hit and hitstop")
	verify(g.effects.loose.size()==1 and g.effects.loose[0][0] is RigidBody3D and g.effects.loose[0][0].angular_velocity.length()>5.,"spinning brass")
	verify(g.effects.smoke.size()==1 and g.effects.smoke[0] is GPUParticles3D and a.muzzle.visible,"smoke and flash")
	verify(g.flat.any(func(v):return v.stream==g.sfx.action and v.pitch_scale>=.96 and v.pitch_scale<=1.04) and g.flat.any(func(v):return v.stream==g.sfx.shot),"action and report layered")
	var pulse=a.camera_kick(.016)
	a.update(.016,Vector2.ZERO,false)
	verify(pulse.x>.005 and a.position.z>-.25 and a.muzzle.visible,"independent camera and weapon punch")
	a.update(.015,Vector2.ZERO,false)
	verify(!a.muzzle.visible,"30 ms flash cutoff")
	verify(g.save() and g.snapshot.injured[0]==17,"leg damage checkpoint")
	var older=g.snapshot.duplicate(true)
	older.erase("injured")
	verify(g.files.valid(g,older),"accept 5.0 save")
	g.start(true)
	e=g.crowd[0]
	verify(e.injured==17 and g.arms.loaded[0]==29,"restore wound and ammunition")
	await frames(3)
	face=e.regions.areas[4].get_child(0).global_position
	g.eye.look_at(face)
	a.shoot()
	verify(g.critical and g.fatal and e.hp<=0 and g.kills==1,"fatal headshot")
	verify(g.effects.fans.size()==1 and g.effects.fans[0].tracks.size()==126 and g.effects.loose.size()==12,"head splash and debris")
	verify(g.flat.any(func(v):return v.stream==g.sfx.crown) and g.flat.any(func(v):return v.stream==g.sfx.finishhit),"layered headshot and kill cues")
	a.update(.3,Vector2.ZERO,false)
	a.reload()
	for j in 20:
		a.update(.02,Vector2.ZERO,false)
		a.animate(0.)
		await frames(1)
	verify(!a.view.mag.visible and g.effects.loose.size()==13,"old magazine released")
	var mag=g.effects.loose.back()[0]
	var y=mag.global_position.y
	for j in 22:
		a.update(.02,Vector2.ZERO,false)
		a.animate(0.)
		await frames(1)
	verify(a.view.mag.visible and mag.global_position.y<y-.27,"new magazine and old one falling")
	await frames(55)
	verify(mag.global_position.y<.14 and mag.global_position.y>.0,"magazine on pavement")
	g.clean()
	await frames(3)
	verify(g.effects.fans.is_empty() and !is_instance_valid(mag),"discard cleanup")
	print("Feedback ",passed," passed, ",failed," failed")
	g.shutdown()
