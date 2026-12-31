extends RefCounted
const Library=preload("res://src/production.gd")
# Preserve the complete bind pose (including fingers and toes). The 19
# gameplay bones supply rotations, never mesh data or vertex weights.
const MAP={1:0,2:1,3:1,4:2,5:3,6:4,8:5,9:6,10:7,11:8,32:9,33:10,34:11,35:12,56:13,57:14,58:15,61:16,62:17,63:18}
const UNIT=.442
var driver:Skeleton3D
var skeleton:Skeleton3D
var rest=[]
var frame=[]
var skin_root
var poses=[]
var local=[]
var parents=[]
func attach(rig):
	driver=rig
	skin_root=Library.instance("zombie")
	rig.add_child(skin_root)
	skeleton=skin_root.find_children("*","Skeleton3D",true,false)[0]
	var mesh=skin_root.find_children("*","MeshInstance3D",true,false)[0]
	rest=Library.binds(mesh)
	# Undo only the author's scene wrapper. Work in bind-space metres.
	skin_root.transform=Transform3D(Basis.from_scale(Vector3.ONE*UNIT),Vector3.ZERO)*(rig.global_transform.affine_inverse()*skeleton.global_transform).affine_inverse()
	frame.resize(rest.size())
	poses.resize(rest.size())
	for i in rest.size():
		frame[i]=Basis.IDENTITY
		if i in [9,10,33,34,56,57,61,62]:
			frame[i]=Basis(Quaternion(rest[i].origin.direction_to(rest[i+1].origin),Vector3.DOWN))
		if i in [11,35]:frame[i]=frame[i-1]*rest[i-1].basis.inverse()
		if i in [58,63]:frame[i]=Basis(Vector3.RIGHT,-.21)
		var parent=skeleton.get_bone_parent(i)
		parents.append(parent)
		local.append(rest[parent].affine_inverse()*rest[i] if parent>=0 else Transform3D.IDENTITY)
		frame[i]=frame[i]*rest[i].basis
		if parent>=0:skeleton.set_bone_pose(i,local[i])
	skeleton.set_bone_pose(0,Transform3D.IDENTITY)
	poses[0]=Transform3D.IDENTITY
	sync()
	return mesh
func sync():
	for i in MAP:
		var target=driver.get_bone_global_pose(MAP[i])
		var parent=parents[i]
		var previous=poses[parent]
		var point=target.origin/UNIT if i==1 else previous*local[i].origin
		var xf=Transform3D(target.basis*frame[i],point)
		poses[i]=xf
		skeleton.set_bone_pose(i,previous.affine_inverse()*xf)
