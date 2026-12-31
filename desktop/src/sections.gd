extends RefCounted
# Build the damaged variants once, before the first wave. Partition triangle
# indices by the strongest joint. The imported meshes and Skin stay immutable.
static var banks={}
var pieces=[]
const JOINT=[-1,4,7,11,14,17]
const DRIVER=[-1,6,10,34,57,62]
const RADII=[0.,.094,.069,.069,.089,.089]
func prepare(body,kind):
	if kind==1:return # The source supplies individual forearms, hands, head and shins.
	if banks.has(kind):
		pieces=banks[kind]
		return
	banks[kind]=pieces
	var src=body.mesh.surface_get_arrays(0)
	var joints:PackedInt32Array=src[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=src[Mesh.ARRAY_WEIGHTS]
	var idx:PackedInt32Array=src[Mesh.ARRAY_INDEX]
	var categories=PackedByteArray()
	categories.resize(joints.size()/4)
	for v in categories.size():
		var k:int=4*v
		for i in range(1,4):
			if weights[v*4+i]>weights[k]:k=v*4+i
		var b=body.skin.get_bind_bone(joints[k])
		if b==6 or b==7:categories[v]=1
		elif b>=10 and b<32:categories[v]=2
		elif b>=34 and b<56:categories[v]=3
		elif b>=57 and b<61:categories[v]=4
		elif b>=62:categories[v]=5
	var sets=[]
	for i in 6:sets.append(PackedInt32Array())
	for k in range(0,idx.size(),3):
		var a:int=categories[idx[k]]
		var b:int=categories[idx[k+1]]
		var c:int=categories[idx[k+2]]
		var group:int=b if b==c else a
		sets[group].append(idx[k])
		sets[group].append(idx[k+1])
		sets[group].append(idx[k+2])
	for indices in sets:
		var mesh=ArrayMesh.new()
		var remap=PackedInt32Array()
		remap.resize(categories.size())
		remap.fill(-1)
		var unique=PackedInt32Array()
		for j in indices.size():
			var n:int=indices[j]
			if remap[n]<0:
				remap[n]=unique.size()
				unique.append(n)
			indices[j]=remap[n]
		var out=[]
		out.resize(Mesh.ARRAY_MAX)
		for channel in [0,1,2,3,4,5,10,11]:
			var data=src[channel]
			if data==null:continue
			var stride:int=data.size()/categories.size()
			var part=data.slice(0,0)
			part.resize(unique.size()*stride)
			var pos=0
			for i in unique:
				for x in stride:
					part[pos]=data[i*stride+x]
					pos+=1
			out[channel]=part
		out[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
		mesh.surface_set_material(0,body.mesh.surface_get_material(0))
		pieces.append(mesh)
var detached=0
var panels=[]
var caps=[]
func cut(z,id,toss=true):
	if id<=0 or (detached & (1<<id)):return
	var sk=z.actor.skeleton
	var body=z.body
	if z.model_id==1:
		if !detached:
			var parts=z.actor.meshes
			panels=[body,parts[4],parts[1],parts[11],parts[5],parts[7]]
		if id in [2,3]:z.actor.meshes[2 if id==2 else 12].visible=false
	elif !detached:
		prepare(body,z.model_id)
		body.mesh=pieces[0]
		panels.append(body)
		for j in range(1,6):
			var part=MeshInstance3D.new()
			part.mesh=pieces[j]
			part.skin=body.skin
			part.material_override=body.material_override
			part.layers=body.layers
			part.custom_aabb=body.custom_aabb
			body.get_parent().add_child(part)
			part.transform=body.transform
			part.skeleton=part.get_path_to(sk)
			panels.append(part)
	detached|=1<<id
	panels[id].visible=false
	if id==1:
		for m in sk.find_children("*","MeshInstance3D",true,false):
			if z.model_id==0 and m.name in ["Object_9","Object_11","Object_13","Object_15"]:m.visible=false
			if z.model_id==2 and m.name in ["Object_6","Object_7"]:m.visible=false
	var joint=JOINT[id]
	for j in range(joint,joint+(1 if id==1 else 2)):z.regions.areas[j].collision_layer=0
	var socket=BoneAttachment3D.new()
	z.bones.add_child(socket)
	socket.bone_idx=joint
	socket.transform=z.bones.get_bone_global_pose(joint)
	var axis=Vector3.UP if id==1 else Vector3.DOWN
	cap(socket,RADII[id],axis)
	caps.append(socket)
	if id==1 or !toss:return
	# Freeze the detached skin at the actual impact pose. Share the same compact
	# mesh and inverse binds as on the actor instead of a generic limb prop.
	var carrier=Node3D.new()
	z.game.add_child(carrier)
	var start=socket.global_position
	var tip=z.bones.to_global(z.bones.get_bone_global_pose(joint+1).origin)
	var midpoint=start.lerp(tip,.58)
	carrier.global_position=midpoint
	var copy=Skeleton3D.new()
	carrier.add_child(copy)
	copy.global_transform=sk.global_transform
	for i in sk.get_bone_count():
		copy.add_bone(sk.get_bone_name(i))
		copy.set_bone_rest(i,sk.get_bone_global_pose(i))
	copy.reset_bone_poses()
	var limb=panels[id].duplicate()
	copy.add_child(limb)
	limb.skeleton=limb.get_path_to(copy)
	limb.visible=true
	if z.model_id==1 and id in [2,3]:
		var hand=z.actor.meshes[2 if id==2 else 12].duplicate()
		copy.add_child(hand)
		hand.skeleton=hand.get_path_to(copy)
		hand.visible=true
	var mount=Node3D.new()
	carrier.add_child(mount)
	mount.global_position=start
	cap(mount,RADII[id],tip.direction_to(start))
	z.game.effects.discard(z.game,carrier,Vector3.ZERO,Vector3(.17,.22,.17),z.vector*3.1+Vector3.UP*2.15,Vector3(4.,-7.,3.),1.8,5.,"crumple")
func cap(host,r,axis):
	var parent=Node3D.new()
	host.add_child(parent)
	parent.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
	# Irregular concentric tissue rings close the opening around a bone shaft.
	var surf=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=[]
	for j in 5:
		var ring=[]
		for k in 21:
			var a=TAU*k/21.
			var radius=r*[1.16,1.05,.44,.31,.0][j]*(1.+sin(a*7.)*.069)
			ring.append(Vector3(cos(a)*radius,r*([-.65,.24,.05,.79,.84][j]+sin(a*5.)*.095),sin(a)*radius))
		rings.append(ring)
	for j in 4:
		for k in 21:
			var l=(k+1)%21
			var c=Color("d9b397") if j>1 else (Color("561114") if j==0 else Color("8b2624"))
			for p in [rings[j][k],rings[j][l],rings[j+1][l],rings[j][k],rings[j+1][l],rings[j+1][k]]:
				surf.set_color(c)
				surf.add_vertex(p)
	surf.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=surf.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.29
	node.material_override=mat
	parent.add_child(node)
