extends SceneTree
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print(("PASS " if value else "FAIL "),note)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	var g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	g.effects.gore=2
	g.arms.slot=2
	for i in [1,2]:g.spawn(Vector3(i,0.,10.),true)
	verify(g.crowd.size()==3 and g.crowd.map(func(x):return x.model_id)==[0,1,2],"mixed roster")
	for z in g.crowd:
		var j=z.model_id
		var sk=z.actor.skeleton
		if j:
			var skin=z.actor.skin_root
			var a=skin.find_children("*","AnimationPlayer",true,false)[0]
			var v=0
			var tri=0
			for mesh in z.actor.meshes:
				for s in mesh.mesh.get_surface_count():
					v+=mesh.mesh.surface_get_array_len(s)
					tri+=mesh.mesh.surface_get_array_index_len(s)/3
			print("ASSET ",j," ",v," ",tri," ",sk.get_bone_count()," ",a.get_animation_list())
			verify(v==[0,3524,18519][j] and tri==[0,4824,32880][j],"geometry "+str(j))
			verify(sk.get_bone_count()==[0,56,66][j] and a.get_animation_list().size()==[0,10,1][j],"skeleton and clips "+str(j))
		var max_reach=0.
		var head_error=0.
		var plants=0
		var finite=true
		var start=z.position
		var peak=0.
		for k in 300:
			var speed=0. if k<30 or k>=240 else (1. if k<150 else 3.25)
			z.clock+=1./60.
			z.position.z+=speed/60.
			z.swing=maxf(0.,.81-(k-240)/60.) if k>=240 else 0.
			z.pose(1./60.,speed)
			z.actor.sync()
			if z.capture.planted:plants+=1
			var head=z.bones.get_bone_global_pose(4).origin
			var i=[6,10,6][j]
			var delta=head.distance_to(z.bones.to_local(sk.to_global(sk.get_bone_global_pose(i).origin)))
			head_error=maxf(delta,head_error)
			if k in [269,270,271,272]:max_reach=maxf(max_reach,z.bones.get_bone_global_pose(8).origin.z)
			if k in range(150,240):peak=maxf(peak,z.capture.run)
			for b in sk.get_bone_count():finite=finite and sk.get_bone_global_pose(b).is_finite()
		print("MOTION ",j," ",z.capture.walk_name," plants=",plants," reach=",max_reach," head error=",head_error)
		verify(finite and peak>.98 and plants>0,"motion "+str(j))
		verify(max_reach>.45,"strike "+str(j))
		verify(head_error<.13,"skull follows "+str(j))
		z.position=start
		z.reset_motion()
		for b in [7,14,4]:
			var area=z.regions.areas[b]
			g.eye.global_position=z.global_position+Vector3.UP*1.35
			g.impact({"collider":area,"position":area.get_child(0).global_position},500. if b==4 else 3.)
		verify(z.hp<=0 and z.sections.detached==22,"injury and death "+str(j))
	for k in 20:
		await physics_frame
		for z in g.crowd:
			z.tick(.016)
			z.present(.5)
	for z in g.crowd.duplicate():
		g.crowd.erase(z)
		g.park(z)
		var fresh=g.spawn(Vector3.ZERO,true,z.serial)
		verify(fresh==z and fresh.hp>0 and !fresh.sections.detached and fresh.actor.skeleton.find_children("*","MeshInstance3D",true,false).all(func(m):return m.visible or m.is_queued_for_deletion()),"pool reset "+str(z.model_id))
	print("RESULT ",passed," passed ",failed," failed")
	g.shutdown()
