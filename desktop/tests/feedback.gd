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
	a.slot=0
	a.select_rig()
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
	verify(g.effects.smoke.size()==9 and g.effects.smoke.filter(func(f):return f is GPUParticles3D and f.emitting).size()==1 and a.muzzle.visible,"smoke and flash")
	verify(g.mix.voices.size()==4 and g.mix.voices.values().all(func(v):return v.playing and v.bus=="Weapons" and v.max_polyphony==6 and v.stream is AudioStreamRandomizer),"four live layers on Weapons")
	var pulse=a.camera_kick(.016)
	a.update(.016,Vector2.ZERO,false)
	verify(pulse.x>.005 and a.spring_pos.z>.025 and a.muzzle.visible,"independent camera and weapon punch")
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
	var original=a.view.mag
	var fresh=a.view.spare
	var drift=0.
	var old_hand=false
	var new_hand=false
	var dropped=false
	var mag
	var y=0.
	a.switch_to(1)
	verify(a.timer>0. and a.switch_pending==-1,"reload owns both hands")
	for j in 160:
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
		var v=a.view
		if v.mag.get_parent()==v.grip:
			drift=maxf(drift,v.grip.global_position.distance_to(v.mag.global_position))
			if v.mag==original:old_hand=true
			if v.mag==fresh:new_hand=true
		if !dropped and original.get_parent() is RigidBody3D:
			dropped=true
			mag=original.get_parent()
			y=mag.global_position.y
		await frames(1)
	verify(old_hand and new_hand and dropped and a.view.event_count==4,"socket -> palm -> physics, pouch -> palm -> socket")
	verify(a.view.mag==fresh and fresh.get_parent()==a.view.socket and a.loaded[0]==30,"new magazine and ammunition seated")
	verify(drift<.0001 and a.view.max_transfer_error<.0001 and a.view.max_transfer_angle<.002,"palm and transfer residuals within tolerance")
	verify(dropped and mag.global_position.y<y-.27,"old magazine falling")
	verify(dropped and mag.global_position.y<.14 and mag.global_position.y>.0,"magazine on pavement")
	a.loaded[0]=1
	a.reload()
	a.update(3.,Vector2.ZERO,false)
	verify(a.view.event_count==4 and a.view.mag.get_parent()==a.view.socket and a.loaded[0]==30,"all contact events crossed in a single long frame")
	g.clean()
	await frames(3)
	verify(g.effects.fans.is_empty() and !is_instance_valid(mag),"discard cleanup")
	print("Feedback ",passed," passed, ",failed," failed")
	g.shutdown()
