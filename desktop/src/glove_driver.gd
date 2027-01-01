extends RefCounted
# Map the solved AKM wrists and phalanges into the actual shotgun hand skin.
# A reference basis at the palm removes FBX roll and the differing thumb axes.
var skin:Skeleton3D
var bind=[]
var input:Skeleton3D
var original
var source_pose=[]
var glove:MeshInstance3D
const DIGITS=[1,5,9,14,18]
var pistol=false
func setup(view,shotgun,sidearm=false):
	pistol=sidearm
	input=view.skeleton if pistol else view.hands
	original=input.find_children("*","MeshInstance3D",true,false)[0]
	if pistol:
		for mesh in input.find_children("*","MeshInstance3D",true,false):
			if "Hand_Mesh_" in mesh.mesh.resource_name:mesh.visible=false
	skin=shotgun.skeleton.duplicate()
	view.add_child(skin)
	skin.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.01),Vector3.ZERO)
	glove=skin.find_children("*","MeshInstance3D",true,false)[0]
	glove.skeleton=glove.get_path_to(skin)
	for i in skin.get_bone_count():bind.append(skin.get_bone_global_pose(i))
	source_pose.resize(input.get_bone_count())
	original.visible=false
	if !pistol:original.mesh=null
	sync()
func palm(w,i,p):
	var x=(p-i).normalized()
	var y=((p+i)*.5-w).slide(x).normalized()
	return Basis(x,y,x.cross(y))
func sync():
	var to_skin=skin.global_transform.affine_inverse()*input.global_transform
	for i in source_pose.size():source_pose[i]=to_skin*input.get_bone_global_pose(i).origin
	if pistol:
		arm(4,6,5)
		arm(28,30,29)
	else:
		arm(4,37,4)
		arm(28,15,8)
func arm(w,s,fore):
	var start=bind[w].origin
	var target=source_pose[s]
	var rot=palm(target,source_pose[s+5],source_pose[s+17])*palm(start,bind[w+5].origin,bind[w+18].origin).transposed()
	var offset=Vector3.ZERO
	for i in range(1,5):offset+=source_pose[s+1+i*4]-target-rot*(bind[w+DIGITS[i]].origin-start)
	target+=offset*.22
	# Preserve sleeve lengths. The shoulder moves off camera while the palm
	# stays locked to the animated grip, including on the way to the pouch.
	var elbow=source_pose[fore]
	for j in [w-1,w-2]:
		var aim=elbow if j==w-1 else source_pose[fore-1]
		var end=target if j==w-1 else elbow
		var d=bind[j+1].origin-bind[j].origin
		var turn=Basis(Quaternion((rot*d).normalized(),aim.direction_to(end)))*rot
		var pos=end-turn*d
		if j==w-1:elbow=pos
		else:skin.set_bone_global_pose(j,Transform3D(turn*bind[j].basis,pos))
	var u=bind[w].origin-bind[w-1].origin
	var bend=Basis(Quaternion((rot*u).normalized(),elbow.direction_to(target)))*rot
	skin.set_bone_global_pose(w-1,Transform3D(bend*bind[w-1].basis,elbow))
	skin.set_bone_global_pose(w,Transform3D(rot*bind[w].basis,target))
	for finger in 5:
		for k in 3:
			var j=w+DIGITS[finger]+k
			var i=s+1+finger*4+k
			var a=skin.get_bone_global_pose(j)
			var original_axis=rot*(bind[j+1].origin-bind[j].origin)
			var axis=source_pose[i+1]-source_pose[i]
			# Cap fingertip convergence to avoid flips on bent fingers.
			var correction=(source_pose[i]-a.origin).limit_length(axis.length()*.28)
			var q=Quaternion(original_axis.normalized(),(axis+correction).normalized())
			a.basis=Basis(q)*rot*bind[j].basis
			skin.set_bone_global_pose(j,a)
