extends SceneTree
var hero=Node3D.new()
func _initialize():call_deferred("go")
func go():
	if OS.get_environment("PATCH"):
		if !ProjectSettings.load_resource_pack(OS.get_environment("PATCH")):quit(3);return
	var enemy=load("res://src/infected.gd")
	enemy.prepare(root)
	root.add_child(hero)
	hero.position=Vector3(0,0,9)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.fov=34.
	cam.position=Vector3(.32,1.26,4.0)
	cam.look_at(Vector3(0,.96,0))
	cam.environment=Environment.new()
	var env=cam.environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("222c37")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("bcdafa")
	env.ambient_light_energy=.23
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	for i in 2:
		var l=DirectionalLight3D.new()
		root.add_child(l)
		l.rotation_degrees=Vector3(-42,-40 if !i else 150,0)
		l.light_energy=.78 if !i else .68
		l.light_color=Color("ffe3cf" if !i else "9ad6ff")
		l.shadow_enabled=!i
		l.directional_shadow_max_distance=10.
		l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	var floor_node=MeshInstance3D.new()
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(70,50)
	var surface=StandardMaterial3D.new()
	surface.albedo_color=Color("242931")
	floor_node.material_override=surface
	root.add_child(floor_node)
	var all=[]
	for i in [1,0,2]:
		var z=enemy.new()
		root.add_child(z)
		z.spawn(self,Vector3((all.size()-1)*1.31,0,0),i,true)
		all.append(z)
	env.fog_enabled=true
	env.fog_density=.009
	env.fog_light_color=Color("2d3946")
	env.fog_light_energy=.4
	var dt=1./60.
	var distance=0.
	hero.position=Vector3(0,0,23)
	for frame in 144:
		for sub in 2:
			var t=(frame*2+sub)*dt
			var speed=smoothstep(.35,.76,t)*(.94+2.26*smoothstep(1.93,2.4,t))*(1.-smoothstep(3.41,3.8,t))
			distance+=speed*dt
			for z in all:
				z.position.z=distance
				z.clock+=dt
				z.swing=clampf(.81-(t-3.78),0.,.81) if t>=3.78 else 0.
				z.pose(dt,speed)
				z.actor.sync()
		var t=frame/30.
		cam.position=Vector3(1.17*cos(.85*t),1.25,distance+4.18+.31*sin(t)-.44*smoothstep(3.6,4.35,t))
		cam.look_at(Vector3(0,1.02+.18*smoothstep(3.6,4.35,t),distance))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"%03d.png"%frame)
	quit()
