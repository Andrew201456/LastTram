extends SceneTree
func _initialize():call_deferred("go")
func go():
	var cam=Camera3D.new()
	root.add_child(cam)
	var w=load("res://src/tempest.gd").new()
	root.add_child(w)
	w.strong=true
	w.setup(cam)
	var lamp=OmniLight3D.new()
	root.add_child(lamp)
	lamp.position=Vector3(0,0,-1.)
	lamp.light_energy=15.
	for n in range(5):
		w.quality(n)
		for mode in 3:
			w.lighting(mode>0,mode==2)
			assert(w.moon.basis.z.distance_to(w.sky_mat.get_shader_parameter("key_dir"))<.00001)
			assert(w.world.ssao_enabled==(n>=2))
			assert(w.world.tonemap_mode==Environment.TONE_MAPPER_ACES)
			assert(w.world.ssr_enabled==(n>=1))
	w.quality(1,true)
	w.lighting(true,true)
	assert(!w.world.sdfgi_enabled and !w.world.volumetric_fog_enabled and !w.world.ssr_enabled)
	for i in 120:w.meter(.016,cam,1.,[lamp])
	var value=w.iris
	for i in 120:w.meter(.016,cam,.17,[])
	assert(value<.92 and w.iris>1.17)
	print("PASS settings logic, daylight, shelter and heat ",value," ",w.iris)
	quit()
