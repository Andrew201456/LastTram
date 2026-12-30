extends SceneTree
func _initialize():call_deferred("go")
func snapshot(v):
	var data=[]
	for m in v.asset.find_children("*","MeshInstance3D",true,false):data.append(m.global_transform)
	for i in v.skeleton.get_bone_count():data.append(v.skeleton.global_transform*v.skeleton.get_bone_global_pose(i))
	return data
func go():
	var node=Node3D.new()
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.add_child(node)
	var v=load("res://ShotgunViewmodel.tscn").instantiate()
	node.add_child(v)
	v.mount()
	var maxerr=0.
	var maxrot=0.
	var maxpump=0.
	var ref=[]
	v.player.play("allanims")
	for i in 721:
		v.player.seek(i/120.,true)
		ref.append(snapshot(v))
	var total=0
	for name in v.SEGMENTS:
		var bounds=v.SEGMENTS[name]
		var span=(bounds[1]-bounds[0])*4
		for i in range(span+1):
			v.clip(name,float(i)/span)
			var original=ref[bounds[0]*4+i]
			var poses=snapshot(v)
			for j in poses.size():
				maxerr=maxf(maxerr,poses[j].origin.distance_to(original[j].origin))
				maxrot=maxf(maxrot,poses[j].basis.x.distance_to(original[j].basis.x))
			v.stabilise()
			if name in ["Fire","Pump","Rack","Idle","Inspect"]:
				maxpump=maxf(maxpump,v.pump.to_global(v.left_contact).distance_to(v.skeleton.to_global(v.skeleton.get_bone_global_pose(4).origin)))
			total+=1
	print("Original ",v.source.length," tracks ",v.source.get_track_count()," total ",total," error (m) ",maxerr," x-axis ",maxrot," pump offset (m) ",maxpump)
	quit(0 if total==728 and maxerr<.00001 and maxpump<.00002 and maxrot<.00001 else 1)
