extends RefCounted
# Only a rigid mount and pose drivers. Keep every original rifle surface.
const Library=preload("res://src/production.gd")
var sk:Skeleton3D
var bind=[]
var align:Transform3D
var box:AABB
var trigger_rest:Basis
var bolt_rest:Vector3
var body=[]
func mount(driver):
	var source=Library.instance("ak47")
	driver.add_child(source)
	sk=source.find_children("*","Skeleton3D",true,false)[0]
	var meshes=sk.find_children("*","MeshInstance3D",true,false)
	bind=Library.binds(meshes[0])
	var axes=Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP).scaled(Vector3.ONE*.01)
	align=Transform3D(axes,Vector3(0.,-.017,-.044))*bind[1].affine_inverse()
	sk.reparent(driver.socket,false)
	sk.transform=align
	for i in bind.size():sk.set_bone_global_pose(i,bind[i])
	var carrier=Node3D.new()
	carrier.name="AK47Magazine"
	driver.socket.add_child(carrier)
	for m in meshes:
		if m.name in ["Object_17","Object_18"]:
			# Single-influence parts follow the same palm and socket, once.
			m.reparent(carrier,false)
			m.skeleton=NodePath("")
			m.transform=align
			var bounds=align*m.mesh.get_aabb()
			box=bounds if !box.has_volume() else box.merge(bounds)
		else:body.append(m)
	source.free()
	trigger_rest=driver.gun.get_bone_pose(2).basis
	bolt_rest=driver.socket.to_local(driver.gun.to_global(driver.gun.get_bone_global_pose(11).origin))
	return carrier
func sync(driver):
	var turn=trigger_rest.inverse()*driver.gun.get_bone_pose(2).basis
	var trigger=bind[2]
	trigger.basis=trigger.basis*turn
	sk.set_bone_global_pose(2,trigger)
	var bolt=bind[3]
	var delta=driver.socket.to_local(driver.gun.to_global(driver.gun.get_bone_global_pose(11).origin))-bolt_rest
	bolt.origin+=align.basis.inverse()*Vector3(0.,0.,clampf(delta.z,-.098,.0))
	sk.set_bone_global_pose(3,bolt)
