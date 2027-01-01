extends SceneTree
var g
var a
var passed=0
var failed=0
func _initialize():call_deferred("go")
func verify(value,note):
	if value:passed+=1
	else:failed+=1
	print("PASS " if value else "FAIL ",note)
func frames(n):
	for i in n:
		a.update(1./60.,Vector2.ZERO,false)
		a.animate(0.)
func go():
	if !"qa" in OS.get_cmdline_user_args():quit(2);return
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	a=g.arms
	g.start()
	g.keys.clear()
	var driver=a.akm
	var meshes=driver.finish.body+driver.mag.get_children()
	var vertices=0
	var triangles=0
	var textures={}
	var materials={}
	for m in meshes:
		for i in m.mesh.get_surface_count():
			vertices+=m.mesh.surface_get_array_len(i)
			triangles+=m.mesh.surface_get_array_index_len(i)/3
			var mat=m.get_active_material(i)
			materials[mat]=true
			for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture,mat.metallic_texture]:
				if tex:textures[tex]=tex.get_size()
	print("AK-47 ",vertices," vertices ",triangles," triangles ",textures.values())
	verify(meshes.size()==4 and vertices==22968 and triangles==24713 and driver.finish.sk.get_bone_count()==5,"rifle geometry")
	verify(materials.size()==2 and textures.size()==6 and textures.values().all(func(size):return size==Vector2(4096,4096)),"original PBR maps")
	var hands=a.shotgun.skeleton.find_children("*","MeshInstance3D",true,false)[0]
	verify(a.sidearm.gloves.glove.mesh==hands.mesh and driver.gloves.glove.mesh==hands.mesh,"shared glove mesh")
	var olds=a.sidearm.skeleton.find_children("*","MeshInstance3D",true,false).filter(func(m):return "Hand_Mesh_" in m.mesh.resource_name)
	verify(olds.size()==2 and olds.all(func(m):return !m.visible),"old pistol hands disabled")
	frames(42)
	var heights=[]
	var ads_curve=[]
	for slot in [0,1,3,2]:
		a.switch_to(slot)
		frames(7)
		verify(a.position.y<-.4,"stowed "+str(slot))
		frames(2)
		verify(a.slot==slot and a.position.y<-.4,"switched below camera "+str(slot))
		frames(21)
		var muzzle=a.transform*a.view.point(a.view.MUZZLE)
		var y=.5+muzzle.y/(2.*muzzle.z*tan(deg_to_rad(a.tune.fov)*.5))
		print("Hip ",slot," muzzle y ",y)
		heights.append(y)
		g.keys[g.files.commands.Aim]=true
		var curve=[]
		for j in 17:
			frames(1)
			curve.append(a.weight)
		if slot==0:ads_curve=curve
		verify(curve==ads_curve and a.weight==1.,"ADS "+str(slot))
		g.keys.clear()
		frames(20)
		var capacity=a.GUNS[slot].capacity
		a.loaded[slot]=capacity-2
		var reserve=a.pockets[slot]
		a.reload()
		frames(ceili(a.total_reload*30.))
		if slot==2:
			print("Shotgun insert ",a.position)
			verify(a.position.y<-.145 and a.shotgun.active=="Insert","lowered tube reload")
		frames(150)
		verify(a.loaded[slot]==capacity and a.pockets[slot]==reserve-2 and a.timer==0.,"reload "+str(slot))
		if slot==0:
			print("Transfer ",driver.max_transfer_error," m ",driver.max_transfer_angle," rad")
			verify(driver.event_count==4 and driver.mag.get_parent()==driver.socket and driver.max_transfer_error<.001 and driver.max_transfer_angle<.003,"four palm and socket transfers")
	verify(heights.max()-heights.min()<.005,"common hip line")
	var district=g.street.get_instance_id()
	var screen=g.get_viewport()
	var slots=a.loaded.duplicate()
	for n in [5,0,1,2,3,4,5,2]:
		g.files.opts.Graphics=n
		g.files.opts.Lighting=n%3
		var t=Time.get_ticks_usec()
		g.options()
		print("SETTINGS ",n," ",Time.get_ticks_usec()-t," us")
		verify(g.adaptive.enabled==(n==5) and g.weather.dusk==(n%3==2) and g.street.get_instance_id()==district and slots==a.loaded,"apply preset "+str(n))
		if n==5:verify(is_equal_approx(screen.scaling_3d_scale,.85) and !g.weather.world.sdfgi_enabled,"GTX initial resolution")
	var scale=g.adaptive
	scale.index=2
	scale.pause=0.
	for i in 60:scale.sample(24.,20.)
	verify(scale.index==1,"sustained GPU pressure")
	for i in 350:scale.sample(12.,9.)
	verify(scale.index==2,"resolution recovers")
	for i in 400:scale.sample(25.,7.)
	verify(scale.index==2,"CPU delay does not lower resolution")
	g.options()
	g.weather.update(.25,g.eye,false)
	g.street.rain(g.weather.wetness,g.weather.gust,g.weather.rain_level)
	verify(g.street.pools.wet.get_shader_parameter("rain_rate")==g.weather.rain_level,"rain coupled to pavement")
	print("Loadout ",passed," passed ",failed," failed")
	g.shutdown()
