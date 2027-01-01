extends SceneTree
var g
var a
var v
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func tick(dt,run=false):
	a.update(dt,Vector2(.001,.002),run)
	a.animate(0.)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	a=g.arms
	v=a.shotgun
	for i in 4:await physics_frame
	tick(.7)
	verify(a.slot==2 and v.visible and !a.akm.visible,"only shotgun drawn")
	verify(FileAccess.get_sha256("res://production/shotgun_animated.glb")=="6c9b87e3bb5fd941fb1b707c7d4faf434c342a53b726a84f83f79271fcc0b07b","verbatim GLB")
	verify(v.source.length==6. and v.source.get_track_count()==69 and v.player.get_animation_list().size()==9,"allanims + 8 slices")
	var meshes=v.asset.find_children("*","MeshInstance3D",true,false)
	var vert=0
	var tri=0
	var mats={}
	var tex={}
	var shapes=0
	for m in meshes:
		shapes+=m.mesh.get_blend_shape_count()
		for i in m.mesh.get_surface_count():
			vert+=m.mesh.surface_get_array_len(i)
			tri+=m.mesh.surface_get_array_index_len(i)/3
			var mat=m.mesh.surface_get_material(i)
			mats[mat]=true
			for k in 18:
				var t=mat.get_texture(k)
				if t:tex[t]=t.get_size()
	print([meshes.size(),vert,tri,mats.size(),tex.values(),v.skeleton.get_bone_count(),shapes])
	verify(meshes.size()==6 and vert==17245 and tri==22556 and shapes==0,"geometry")
	verify(mats.size()==2 and tex.size()==6 and tex.values().all(func(size):return size==Vector2(2048,2048)),"materials & maps")
	verify(v.skeleton.get_bone_count()==50,"rig")
	g.keys[-2]=true
	tick(.25)
	verify(a.weight==1. and g.eye.fov==51.,"ADS")
	g.keys.clear()
	tick(.25,true)
	verify(a.weight==0. and a.hurry>0.,"sprint")
	tick(.32)
	a.examine()
	tick(1.)
	verify(v.active=="Inspect","inspection")
	tick(1.6)
	var e=g.crowd[0]
	e.position=Vector3(0,0,10)
	e.hp=1000.
	e.pose(.016,1.)
	e.reset_motion()
	for i in 3:await physics_frame
	g.eye.look_at(e.regions.areas[4].get_child(0).global_position)
	a.shoot()
	a.shoot()
	tick(.01)
	verify(a.loaded[2]==5 and v.active=="Fire" and e.hp<1000.,"hit and double fire lock")
	tick(.41)
	verify(v.active=="Pump","pump stroke")
	var loose=g.effects.loose.size()
	tick(.11)
	verify(g.effects.loose.size()==loose+1 and g.effects.loose[-1][0] is RigidBody3D,"ejection at port")
	a.reload()
	tick(.37)
	verify(v.active=="Reach","queued reload")
	tick(.45)
	verify(v.active=="Insert" and v.shell.visible and a.loaded[2]==5,"shell in hand")
	tick(.2)
	verify(a.loaded[2]==6 and a.pockets[2]==35,"one round seated")
	tick(1.)
	for fps in [24,30,60,144,240]:
		a.loaded[2]=0
		a.pockets[2]=10
		a.reload()
		var rack=false
		var steps=0
		while a.timer>0 and steps<fps*7:
			tick(1./fps)
			rack=rack or v.active=="Rack"
			steps+=1
		verify(rack and a.timer==0. and a.loaded[2]==6 and a.pockets[2]==4,"empty reload at %d Hz"%fps)
	a.loaded[2]=1
	a.pockets[2]=2
	a.reload()
	tick(4.)
	verify(a.loaded[2]==3 and a.pockets[2]==0,"multi-event frame")
	a.pockets[2]=10
	a.reload()
	tick(.4)
	a.shoot()
	tick(1.6)
	verify(a.timer==0. and a.loaded[2]==4 and a.pockets[2]==9,"interruption")
	e.hp=60.
	g.save()
	g.start(true)
	verify(a.slot==2 and a.loaded[2]==4 and a.pockets[2]==9,"restore")
	g.command("Rifle")
	tick(.4)
	verify(a.slot==0 and !v.visible and a.akm.visible,"rifle")
	g.command("Pistol")
	tick(.4)
	verify(a.slot==1 and !v.visible and a.sidearm.visible,"Mark 23")
	var old=g.files.record(g)
	old.erase("shotgun")
	old.erase("carbine")
	g.snapshot=old
	g.start(true)
	verify(a.slot==1 and a.loaded==[30,14,6,30],"old save")
	g.command("Shotgun")
	tick(.4)
	verify(a.slot==2 and !a.akm.visible,"switch back")
	print("Shotgun ",passed," passed, ",failed," failed")
	g.shutdown()
	if failed:quit(1)
