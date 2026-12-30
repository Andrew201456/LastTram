extends SceneTree
func _initialize():call_deferred("go")
func go():
	var s=load("res://src/boulevard.gd").new()
	root.add_child(s)
	s.add_child(s.blocks)
	s.road.region=Rect2i(-42,-84,85,110)
	s.road.update()
	s.floorways()
	s.house(Vector3(-6,0,-12),0.,3,true)
	s.house(Vector3(6,0,-12),0.,3,false)
	s.vehicle(Vector3(-1,0,-4),.65,false)
	var eye=Camera3D.new()
	root.add_child(eye)
	eye.environment=load("res://Night.tres").duplicate()
	eye.environment.background_mode=Environment.BG_COLOR
	eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	eye.environment.background_color=Color("314358")
	eye.position=Vector3(0,1.63,2)
	var lamp=DirectionalLight3D.new()
	lamp.rotation_degrees=Vector3(-36,8,2)
	root.add_child(lamp)
	print("ready")
	for id in ["TAA","MSAA","FSR2"]:
		root.use_taa=id=="TAA"
		root.msaa_3d=Viewport.MSAA_2X if id=="MSAA" else Viewport.MSAA_DISABLED
		root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if id=="FSR2" else Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale=.70 if id=="FSR2" else 1.
		root.fsr_sharpness=.38
		eye.position.x=0.
		for i in 6:await RenderingServer.frame_post_draw
		var t=Time.get_ticks_msec()
		for i in 8:
			eye.position.x=(i+1)*.008
			await RenderingServer.frame_post_draw
			if i==6:
				root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+id+"-prev.png")
		var elapsed=Time.get_ticks_msec()-t
		print("AA ",id," ",root.use_taa," ",root.msaa_3d," ",root.scaling_3d_mode," ",root.scaling_3d_scale," ",elapsed,"ms 8 frames incl. one readback")
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+id+".png")
	quit()
