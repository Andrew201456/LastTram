extends SceneTree
var g
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func wait_ticks(n):
	for k in n:await physics_frame
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	var a=g.arms
	var z=g.spawn(Vector3(0,0,10.),true,0)
	await wait_ticks(4)
	for i in 12:z.pose(.016,1.)
	var far=z.bones.get_bone_global_pose(12).origin.z
	z.position.z=13.1
	for i in 27:z.pose(.016,1.)
	var close=z.bones.get_bone_global_pose(12).origin.z
	print("forward ",far," -> ",close," amount ",z.upper.blend)
	verify(close>.464 and close>far+.096,"dynamic reach within 2.5m")
	z.position.z=10.
	for i in 42:z.pose(.016,1.)
	await wait_ticks(3)
	verify(z.regions.areas.size()==19,"nineteen hit volumes")
	for j in [4,2,6,10,14,17]:
		var aim=z.regions.areas[j].get_child(0).global_position
		var r=a.trace_shot((aim-g.eye.global_position).normalized()*9.)
		var id=-1
		if r and r.collider is Area3D:id=r.collider.get_meta("bone")
		print("TRACE ",j," -> ",id," ",aim)
		verify(j==id or (j==2 and id==1),"ray hits joint "+str(j))
	var p=z.regions.areas[6].global_position
	z.contact(p,Vector3.FORWARD,6)
	z.struck(12,false)
	await wait_ticks(1)
	print("flinch ",z.physics.links.map(func(b):return int(b.is_simulating_physics())))
	verify(z.physics.links[6].is_simulating_physics() and !z.physics.links[0].is_simulating_physics(),"live partial physics")
	var initial=z.physics.links[6].global_transform
	for i in 6:
		z.tick(1./60.)
		await wait_ticks(1)
	print("Delta ",z.physics.links[6].global_position.distance_to(initial.origin))
	verify(initial!=z.physics.links[6].global_transform,"arm impulse displacement")
	for i in 16:
		z.tick(1./60.)
		await wait_ticks(1)
	verify(!z.physics.simulator.is_simulating_physics(),"handoff back to mocap")
	z.contact(z.regions.areas[14].global_position,Vector3.FORWARD,14)
	z.struck(4,false)
	for i in 38:
		z.tick(1./60.)
		await wait_ticks(1)
	verify(z.injured==14 and z.velocity.length()<z.pace*.8,"reduced pace after leg hit")
	z.contact(z.regions.areas[4].global_position,Vector3.FORWARD,4)
	z.struck(250,true)
	await wait_ticks(1)
	verify(!z.upper.graph.active and z.physics.links.all(func(b):return b.is_simulating_physics()),"full native physics")
	verify(z.regions.areas.all(func(v):return v.collision_layer==0),"no postmortem hits")
	for i in 197:
		z.tick(1./60.)
		await wait_ticks(1)
		if i in [3,20,60,120,180]:print("BODY ",i," ",z.corpse.point[0]," head ",z.corpse.point[4]," vis ",z.bones.to_global(z.bones.get_bone_global_pose(4).origin))
	verify(z.corpse.sleeping and !z.corpse.fallback and z.corpse.point[4].y<.56 and z.corpse.point[4].y>-.01,"native floor contact and settling")
	g.shutdown()
	print("Kinetic ",passed," passed, ",failed," failed")
