extends RefCounted
# Per-joint capsules use a dedicated query layer. Character collision
# remains a single swept capsule for navigation and separation.
const TIP=[Vector3(0,.098,.034),Vector3(0,-.117,.012),Vector3(0,-.117,.012),Vector3(0,-.046,.137),Vector3(0,-.046,.137)]
const END=[1,2,3,4,-1,6,7,8,-2,10,11,12,-3,14,15,-4,17,18,-5]
const WIDTH=[.144,.147,.17,.072,.113,.065,.071,.056,.049,.065,.071,.056,.049,.098,.072,.055,.098,.072,.055]
var areas=[]
static func axis(z,i):
	var j=END[i]
	return z.POS[j]-z.POS[i] if j>=0 else TIP[-1-j]
static func volume(z,i,physical):
	var node=CollisionShape3D.new()
	var shape=CapsuleShape3D.new()
	var v=axis(z,i)
	shape.radius=WIDTH[i]*(.84 if physical else 1.)
	shape.height=maxf(shape.radius*2.,v.length()+shape.radius*(.32 if physical else .81))
	node.shape=shape
	node.basis=Basis(Quaternion(Vector3.UP,v.normalized()))
	if !physical:node.position=v*.5
	return node
func setup(z):
	for i in 19:
		var socket=BoneAttachment3D.new()
		z.bones.add_child(socket)
		socket.bone_idx=i
		var area=Area3D.new()
		area.set_disable_scale(true)
		area.monitoring=false
		area.collision_layer=8
		area.collision_mask=0
		area.set_meta("target",z)
		area.set_meta("bone",i)
		socket.add_child(area)
		area.add_child(volume(z,i,false))
		areas.append(area)
func disable():
	for a in areas:a.collision_layer=0
