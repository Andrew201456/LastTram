extends RefCounted
# Evaluate the upper-body tracks in simulation time, after motion capture
# and leg IK. No root/leg tracks are authored into this mixer.
var graph=AnimationTree.new()
var live=Animation.new()
var blend=.0
const ID=[1,2,3,4,5,6,7,8,9,10,11,12]
const TARGET=[
	Vector3(.107,0,.03),Vector3(.142,-.068,-.04),Vector3(-.145,.046,.09),Vector3(-.059,0,-.078),
	Vector3(0,-.164,.052),Vector3(-1.61,.0,.096),Vector3(-.395,-.25,-.11),Vector3(.21,-.04,.18),
	Vector3(0,.226,-.053),Vector3(-1.82,.12,-.07),Vector3(-.309,.14,.12),Vector3(.27,.1,-.28)]
func setup(actor):
	var db=AnimationLibrary.new()
	var reach=Animation.new()
	var tension=Animation.new()
	var player=AnimationPlayer.new()
	actor.add_child(player)
	for j in ID.size():
		var idx=ID[j]
		for clip in [live,reach,tension]:
			var tr=clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(tr,NodePath(str(actor.bones.name)+":"+actor.NAMES[idx]))
			var rot=Quaternion.IDENTITY
			if clip==reach:rot=Quaternion.from_euler(TARGET[j])
			if clip==tension:
				rot=Quaternion.from_euler(Vector3(.11,.02,.08)*(1. if idx in [7,11,8,12] else .15))
			clip.rotation_track_insert_key(tr,0.,rot)
	var tree=AnimationNodeBlendTree.new()
	var i=0
	for key in ["capture","grasp","strain"]:
		db.add_animation(key,[live,reach,tension][i])
		var node=AnimationNodeAnimation.new()
		node.animation=key
		tree.add_node(key,node,Vector2(0,i*110))
		i+=1
	tree.add_node("Extend",AnimationNodeBlend2.new(),Vector2(220,0))
	tree.add_node("Tense",AnimationNodeAdd2.new(),Vector2(420,0))
	tree.connect_node("Extend",0,"capture")
	tree.connect_node("Extend",1,"grasp")
	tree.connect_node("Tense",0,"Extend")
	tree.connect_node("Tense",1,"strain")
	tree.connect_node("output",0,"Tense")
	player.add_animation_library("",db)
	graph.active=false
	graph.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	actor.add_child(graph)
	graph.anim_player=graph.get_path_to(player)
	graph.tree_root=tree
	graph.active=true
func update(z,dt,d):
	var near=1.-smoothstep(1.05,2.5,d)
	var striking=sin(PI*clampf(z.swing/.81,0.,1.))
	blend=lerpf(blend,near*(1.-striking*.93),1.-exp(-dt*12.))
	var sk=z.bones
	var relax=(1.-striking)*(1.-blend)*lerpf(.54,.18,z.gait)
	for j in [6,10]:
		var drop=(.44+.065*sin(z.phase+j))*(.91+.2*z.quirk)*relax
		var side=1. if j==6 else -1.
		var loose=sin(z.phase+j+z.serial)
		var upper=Quaternion(Vector3.RIGHT,drop+.108*relax*sin(j+z.quirk*14.))*sk.get_bone_pose_rotation(j)
		var hang=Quaternion.from_euler(Vector3(-.26+.16*loose,.034*side,side*(.14+.089*loose)))
		sk.set_bone_pose_rotation(j,upper.slerp(hang,relax*.57))
		var bent=Quaternion.from_euler(Vector3(-.23-.13*loose,side*.11,-.138*side))
		sk.set_bone_pose_rotation(j+1,sk.get_bone_pose_rotation(j+1).slerp(bent,relax*.47))
	if blend>.0005:
		for k in ID.size():live.track_set_key_value(k,0,sk.get_bone_pose_rotation(ID[k]))
		graph.set("parameters/Extend/blend_amount",blend*.58*(1.-striking))
		graph.set("parameters/Tense/add_amount",blend*(.5+.48*sin(z.clock*5.7)))
		graph.advance(dt)
	# Reject bilateral arm spread after retargeting in character space.
	# Redirect elbows down and forward, preserving the captured wrist tracks.
	var left=sk.get_bone_global_pose(6).origin.direction_to(sk.get_bone_global_pose(8).origin)
	var right=sk.get_bone_global_pose(10).origin.direction_to(sk.get_bone_global_pose(12).origin)
	var spread=smoothstep(.35,.76,minf(left.x,-right.x))
	if spread>0.:
		for j in [6,10]:
			var arm=sk.get_bone_global_pose(j)
			var dir=arm.origin.direction_to(sk.get_bone_global_pose(j+1).origin)
			var aim=Vector3(.17,-.79,.58) if j==6 else Vector3(-.2,-.92,.34)
			var fix=Quaternion.IDENTITY.slerp(Quaternion(dir,aim.normalized()),spread)
			var local=sk.get_bone_global_pose(j-1).basis.inverse()*Basis(fix)*arm.basis
			sk.set_bone_pose_rotation(j,local.get_rotation_quaternion())
			var elbow=Quaternion(Vector3.RIGHT,-.49 if j==6 else -.36)
			sk.set_bone_pose_rotation(j+1,sk.get_bone_pose_rotation(j+1).slerp(elbow,spread))
	var time=z.clock
	var phase=z.phase
	var lean=z.dying_side*(.035+.039*z.quirk)
	var glitch=pow(maxf(0.,cos(time*2.15+z.quirk*21.)),28.)*sin(time*32.)
	var injured=z.injured
	var dip=maxf(0.,sin(phase+(PI if injured>15 else 0.)))
	var limp=(.028 if injured<0 else .128)*z.gait*dip
	var sign_leg=1. if injured<16 else -1.
	for j in [1,2,3]:
		var delta=Vector3(.3*limp,.2*lean+.018*sin(time*2.3),lean+.018*sin(phase)+sign_leg*limp)
		if j==3:delta=Vector3(.115*glitch,.077*sin(time*1.52)+.088*glitch,-2.36*lean+.134*glitch)
		if j==2:
			delta*=.54
			delta.x+=relax*(.084+z.quirk*.095)
			delta.z+=relax*(.103*sin(z.quirk*23.+.6)+.041*sin(phase))
		if j==3:delta.x-=relax*.067
		sk.set_bone_pose_rotation(j,sk.get_bone_pose_rotation(j)*Quaternion.from_euler(delta))
	if injured>=13:
		var j=14 if injured<16 else 17
		sk.set_bone_pose_rotation(j,sk.get_bone_pose_rotation(j)*Quaternion(Vector3.RIGHT,.072+.86*limp))
		sk.set_bone_pose_position(0,sk.get_bone_pose_position(0)-Vector3.UP*.285*limp)
