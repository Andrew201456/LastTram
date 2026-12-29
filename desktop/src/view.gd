extends Node3D
const Library=preload("res://src/production.gd")
const HAND_UNIT=.0089
const MUZZLE=Vector3(-.0703,1.5058,1.10)
const PORT=Vector3(-.101,1.497,.627)
const PIVOT=Vector3(-.0703,1.5058,.557)
var rifle
var arms
var source:Skeleton3D
var target:Skeleton3D
var anim:AnimationPlayer
var binds=[]
var anchor:Transform3D
var loaded_clip=""
var socket=Transform3D.IDENTITY
var mag
var hand_positions=[]
func mount():
	rifle=Library.instance("animated_fps_m4a4")
	arms=Library.instance("first_person_arms")
	add_child(rifle)
	add_child(arms)
	source=rifle.find_children("*","Skeleton3D",true,false)[0]
	target=arms.find_children("*","Skeleton3D",true,false)[0]
	mag=rifle.find_children("*","MeshInstance3D",true,false)[5]
	binds=Library.binds(arms.find_children("*","MeshInstance3D",true,false)[0])
	arms.scale=Vector3.ONE*HAND_UNIT
	anim=rifle.find_children("*","AnimationPlayer",true,false)[0]
	var skin=rifle.find_children("*","MeshInstance3D",true,false)[0].skin
	anchor=skin.get_bind_pose(109)
	sample("Shoot",0.)
	var facing=Basis(Vector3.UP,PI)
	transform=Transform3D(facing,-(facing*PIVOT))*socket.affine_inverse()
func point(p):
	return transform*socket*p
func sample(clip,t):
	mag.visible=clip!="Reload" or t<.355 or t>=.475
	if clip!=loaded_clip:
		source.reset_bone_poses()
		anim.play("Armature|"+clip)
		loaded_clip=clip
	anim.seek(t,true)
	socket=rifle.global_transform.affine_inverse()*source.global_transform*source.get_bone_global_pose(109)*anchor
	# Camera-space wrist targets from the author's hidden performance skeleton.
	var ref=global_transform.affine_inverse()*source.global_transform
	hand_positions.resize(81)
	for i in range(3,80):
		hand_positions[i]=(ref*source.get_bone_global_pose(i).origin)/HAND_UNIT
	hand(4,49)
	hand(28,5)
func palm(a,b):
	var z=a.normalized()
	var y=z.cross(b).normalized()
	return Basis(y.cross(z),y,z)
func aim(r,a,b):
	return Basis(Quaternion((r*a).normalized(),b.normalized()))*r
func pose(i,r,pos):
	target.set_bone_global_pose(i,Transform3D(r*binds[i].basis,pos))
func hand(w,h):
	var p=hand_positions
	var wrist=p[h]
	var base=palm(binds[w+5].origin-binds[w].origin,binds[w+18].origin-binds[w].origin)
	var r=palm(p[h+2]-wrist,p[h+27]-wrist)*base.inverse()
	# Keep the upper sleeve behind the lower frustum on the shorter arm rig.
	# Camera-space pole prevents a rolled weapon from swinging the shoulder into view.
	var eye=get_parent().transform*transform
	var body_point=Vector3(-.25 if w==4 else .24,-.39,.068)
	var aim_point=(eye.affine_inverse()*body_point)/HAND_UNIT
	var pole=p[h-1]+(Vector3(4.,-10.,1.) if w==4 else Vector3(-2.,-3.,0.))
	var fore=aim(r,binds[w].origin-binds[w-1].origin,wrist-pole.lerp(aim_point,.35))
	var elbow=wrist+fore*(binds[w-1].origin-binds[w].origin)
	var shoulder=elbow.direction_to(aim_point)
	var upper=aim(fore,binds[w-2].origin-binds[w-1].origin,shoulder)
	pose(w-2,upper,elbow+upper*(binds[w-2].origin-binds[w-1].origin))
	pose(w-1,fore,elbow)
	pose(w,r,wrist)
	pose(w+13,r,wrist+r*(binds[w+13].origin-binds[w].origin))
	for pair in [[1,8],[5,2],[9,13],[14,20],[18,27]]:
		var a=w+pair[0]
		var j=h+pair[1]
		var finger=wrist+r*(binds[a].origin-binds[w].origin)
		var rot=r
		for k in 3:
			var i=a+k
			var axis=binds[i+1].origin-binds[i].origin if k<2 else binds[i].origin-binds[i-1].origin
			rot=aim(rot,axis,p[j+k+1]-p[j+k].lerp(finger,.58))
			pose(i,rot,finger)
			finger+=rot*axis
func drop_magazine(game):
	# A second instance of the same unaltered mesh. Use the evaluated pose
	# of the magazine bone at release, with the original local pivot.
	var centre=mag.mesh.get_aabb().get_center()
	var xform=source.global_transform*source.get_bone_global_pose(111)*mag.skin.get_bind_pose(111)
	var carrier=Node3D.new()
	game.add_child(carrier)
	carrier.global_transform=Transform3D((xform.basis.scaled(-Vector3.ONE)).orthonormalized(),xform*centre)
	var part=MeshInstance3D.new()
	part.mesh=mag.mesh
	part.skeleton=NodePath("")
	carrier.add_child(part)
	part.transform=carrier.global_transform.affine_inverse()*xform
	var v=game.hero.velocity*.49+game.eye.global_basis*Vector3(-.44,-.86,-.59)
	game.effects.discard(game,carrier,Vector3.ZERO,Vector3(.026,.197,.082),v,Vector3(3.2,1.3,-4.1),.29,6.,"magfloor")
