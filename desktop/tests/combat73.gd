extends SceneTree
var g
var a
var failed=0
var count=0
func _initialize():call_deferred("go")
func verify(value,note):
	if !value:failed+=1
	count+=1
	print("PASS " if value else "FAIL ",note)
func damage(z,id,harm):
	var area=z.regions.areas[id]
	g.impact({"collider":area,"position":area.get_child(0).global_position},harm)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.start()
	g.set_physics_process(false)
	g.set_process(false)
	a=g.arms
	for i in 3:await physics_frame
	var z=g.crowd[0]
	z.position=g.hero.position+Vector3.FORWARD*3.
	z.pose(.016,1.)
	z.reset_motion()
	for i in 3:await physics_frame
	g.effects.gore=0
	damage(z,1,1.)
	verify(g.effects.fans.is_empty() and g.effects.marks.is_empty() and z.wounds.is_empty(),"gore disabled")
	g.effects.gore=2
	var pieces=z.sections.pieces
	var idx=0
	for mesh in pieces:idx+=mesh.surface_get_array_index_len(0)
	verify(pieces.size()==6 and idx==288564,"cut variants conserve source triangles")
	damage(z,7,9.)
	verify(z.sections.detached==4 and z.regions.areas[8].collision_layer==0 and z.sections.panels[2].visible==false,"left forearm detaches")
	damage(z,14,9.)
	for i in 49:z.pose(.016,.4)
	verify(z.crawl>=.99 and z.bones.get_bone_global_pose(0).origin.y<.3 and z.sections.detached==20,"crawl and left leg")
	g.save()
	g.start(true)
	z=g.crowd[0]
	verify(z.sections.detached==20 and z.injured==14,"restore limb state")
	damage(z,4,500.)
	verify(z.hp<=0 and z.sections.detached==22 and z.regions.areas[4].collision_layer==0,"fatal headshot")
	var v=z.death_style
	g.files.opts.Graphics=0
	for i in 4:
		var next=g.spawn(Vector3(i,0.,0.),true,i)
		damage(next,2,500.)
		verify(v!=next.death_style,"alternate death impulses")
		v=next.death_style
	verify(g.effects.corpses.size()==3 and z.corpse.sleeping,"bounded ragdolls")
	g.effects.tick(.16)
	verify(g.effects.marks.any(func(m):return m.get_meta("pool") and m.scale.x<.9),"pool growth")
	for i in 60:g.effects.tick(1.0/60.)
	g.effects.tick(38.)
	verify(g.effects.marks.is_empty(),"decal expiry")
	g.start()
	g.eye.rotation.x=.25
	a.slot=0
	a.select_rig()
	a.first=0.
	var old=a.rounds
	var now=Time.get_ticks_msec()
	for j in 180:
		if j%6==0:a.shoot()
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
		g.effects.tick(1./60.)
		while Time.get_ticks_msec()<now+(j+1)*1000./60.:await process_frame
	verify(a.rounds-old==30 and a.loaded[0]==0 and g.effects.trails.size()>0,"30 real AKM shots, tracers, ammo")
	verify(a.akm.gloves.glove.mesh==a.shotgun.asset.find_child("Object_79",true,false).mesh and !a.akm.gloves.original.visible,"shared glove mesh and hidden bare arms")
	for i in 90:
		a.camera_kick(.016)
		a.update(.016,Vector2.ZERO,false)
	verify(a.spring_pos.length()<.0001 and a.punch.length()<.0001,"recoil settles")
	print("Combat ",count-failed," passed, ",failed," failed")
	g.shutdown()
