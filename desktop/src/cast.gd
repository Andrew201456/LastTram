extends RefCounted
# Driver order = Pelvis, Lumbar, Thorax, Neck, Skull, L/R arms and L/R legs.
# These are Skeleton3D indices, not Skin bind slots.
const Library=preload("res://src/production.gd")
const MAP=[[],[1,6,7,9,10,34,35,36,37,16,17,18,19,52,53,54,2,3,4],
	[1,2,4,5,6,8,9,10,11,32,33,34,35,56,57,58,61,62,63]]
const ASSETS=["zombie","pxl","oscar"]
const UNIT=[.442,.01032,.01024]
const PARENTS=[-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,0,16,17]
static var rigs={}
static var takes={}
static var extra={}
const ACCESSORY=[[],[5,11,12,13,14,15,20,21,22,23,24,25,26,27,28,29,30,31,32,33,38,39,40,41,42,43,44,45,46,47,48,49,50,51,55],[59,64]]
static func prepare(host):
	if !rigs.is_empty():return
	for kind in [1,2]:
		var root=Library.instance(ASSETS[kind])
		host.add_child(root)
		var s=root.find_children("*","Skeleton3D",true,false)[0]
		var player=root.find_children("*","AnimationPlayer",true,false)[0]
		var map=MAP[kind]
		var bind=[]
		var local=[]
		for i in s.get_bone_count():
			bind.append(s.get_bone_global_rest(i))
			local.append(s.get_bone_rest(i))
		var axes=[]
		var points=[]
		var origin=bind[1].origin
		for j in 19:
			var a=map[j]
			var basis=Basis.IDENTITY
			if j in [6,7,10,11,13,14,16,17]:
				basis=Basis(Quaternion(bind[a].origin.direction_to(bind[map[j+1]].origin),Vector3.DOWN))
			if j in [8,12]:basis=axes[j-1]*bind[map[j-1]].basis.inverse()
			var parent=PARENTS[j]
			var v=Vector3.UP*origin.y*UNIT[kind]
			if j:
				var p=map[parent]
				v=points[parent]+axes[parent]*bind[p].basis.inverse()*(bind[a].origin-bind[p].origin)*UNIT[kind]
			points.append(v)
			axes.append((basis*bind[a].basis).orthonormalized())
		rigs[kind]=[axes,points,bind,local]
		# Bake only the common animation driver during loading. The original
		# clips, skins, each author's fingers, face and mesh data stay on the GLB.
		for name in player.get_animation_list():
			if name in ["Walk","Walk1","Run"]:continue # duplicates with forward travel
			player.play(name)
			var length=player.current_animation_length
			var n=roundi(length*60.)
			var frames=[]
			var details=[]
			for k in n+1:
				var t=float(k)/n
				player.seek(length*t,true)
				var root_pos=s.get_bone_global_pose(1).origin
				var offset=(root_pos-origin)*UNIT[kind]
				if kind==2:
					# Remove net travel but retain part of the lateral lurch.
					offset.x*=.23
					offset.z=0.
				elif name.ends_with("_InPlace"):offset.z=0.
				var sample=[offset]
				var rotations=[]
				for j in 19:
					var q=(s.get_bone_global_pose(map[j]).basis*axes[j].transposed()).orthonormalized().get_rotation_quaternion()
					rotations.append(q)
					sample.append(q if j==0 else rotations[PARENTS[j]].inverse()*q)
				frames.append(sample)
				var accents=[]
				for i in ACCESSORY[kind]:accents.append(s.get_bone_pose_rotation(i))
				details.append(accents)
			takes[name]=frames
			if details:extra[name]=details
		root.free()

var driver:Skeleton3D
var skeleton:Skeleton3D
var skin_root
var kind=0
var meshes=[]
var basis=[]
var ordered=[]
var parent=[]
var local=[]
var poses=[]
var details
func attach(rig):
	driver=rig
	skin_root=Library.instance(ASSETS[kind])
	rig.add_child(skin_root)
	skeleton=skin_root.find_children("*","Skeleton3D",true,false)[0]
	meshes=skin_root.find_children("*","MeshInstance3D",true,false)
	var wrapper=rig.global_transform.affine_inverse()*skeleton.global_transform
	skin_root.transform=Transform3D(Basis.from_scale(Vector3.ONE*UNIT[kind]),Vector3.ZERO)*wrapper.affine_inverse()
	var info=rigs[kind]
	var bind=info[2]
	local=info[3]
	skeleton.reset_bone_poses()
	poses.resize(bind.size())
	poses[0]=Transform3D.IDENTITY
	for i in range(1,bind.size()):
		var j=MAP[kind].find(i)
		if j<0:
			if kind==1 and i==8:j=2
			elif kind==2 and i==3:j=1
			else:continue
		ordered.append([i,j])
		parent.append(skeleton.get_bone_parent(i))
		basis.append(info[0][j]*bind[MAP[kind][j]].basis.inverse()*bind[i].basis)
	sync()
	return meshes[2] if kind==2 else meshes[0]
func sync():
	for k in ordered.size():
		var i=ordered[k][0]
		var j=ordered[k][1]
		var aim=driver.get_bone_global_pose(j)
		var p=poses[parent[k]]
		var at=aim.origin/UNIT[kind] if i==1 else p*local[i].origin
		var xf=Transform3D(aim.basis*basis[k],at)
		poses[i]=xf
		skeleton.set_bone_pose(i,p.affine_inverse()*xf)
	if details and details.accents.size()==ACCESSORY[kind].size():
		for i in details.accents.size():skeleton.set_bone_pose_rotation(ACCESSORY[kind][i],details.accents[i])
