extends Node3D
var night=preload("res://Night.tres")
var world=night.duplicate(true)
var moon=DirectionalLight3D.new()
var splash=GPUParticles3D.new()
var drops=GPUParticles3D.new()
var rainfall=ParticleProcessMaterial.new()
var sky_mat=ShaderMaterial.new()
var strong=RenderingServer.get_current_rendering_method()=="forward_plus"
var last_energy=0.
var next_flash=7.
var flash=0.
var delay=0.
var time=0.
var lens=CameraAttributesPractical.new()
var high=false
var lowfog=[]
var daylight=true
var streaks=CPUParticles3D.new()
var dusk=false
var wetness=.73
var gust=.34
var rain_level=.81
var rain_budget=1.
var mist=false
var bounce=DirectionalLight3D.new()
var exposure=1.
var adaptation=1.
var iris=1.
var fill_tint=Color.WHITE
var rim_tint=Color.WHITE
var warm_glow=.0
func lighting(day,afternoon=false):
	dusk=day and afternoon
	daylight=day
	var mode=2 if dusk else (1 if day else 0)
	sky_mat.set_shader_parameter("dusk",dusk)
	sky_mat.set_shader_parameter("daylight",daylight)
	moon.rotation_degrees=[Vector3(-32.,149.,0.),Vector3(-41.,151.,0.),Vector3(-18.5,165.,0.)][mode]
	moon.light_color=[Color("b1cdf7"),Color("ffefdd"),Color("ffd19a")][mode]
	sky_mat.set_shader_parameter("key_dir",moon.basis.z)
	moon.light_specular=[.28,.19,.32][mode]
	moon.shadow_opacity=[.84,.71,.86][mode]
	bounce.light_color=[Color("b8cce3"),Color("d4dcdc"),Color("e4cbb1")][mode]
	bounce.light_energy=[.52,.68,.77][mode]
	bounce.light_specular=.14
	world.ambient_light_color=[Color("819aba"),Color("c2cacc"),Color("abbfd3")][mode]
	world.ambient_light_energy=([.66,.68,.77] if strong else [.61,.57,.694])[mode]
	world.ambient_light_sky_contribution=[.36,.52,.46][mode]
	world.fog_light_color=[Color("647e9c"),Color("b7c5c7"),Color("95abbd")][mode]
	world.fog_light_energy=[.56,.79,.79][mode]
	world.fog_sun_scatter=[.034,.068,.071][mode]
	world.fog_density=([.0045,.0044,.0036] if mist else [.012,.0103,.0089])[mode]
	world.fog_height=.74
	world.fog_height_density=.27 if dusk else .22
	world.fog_sky_affect=.135
	world.tonemap_mode=Environment.TONE_MAPPER_ACES
	world.tonemap_white=5.8
	exposure=([1.028,.938,1.016] if strong else [.967,.853,.918])[mode]
	world.tonemap_exposure=exposure*iris
	world.adjustment_enabled=true
	world.adjustment_brightness=1.013
	world.adjustment_contrast=1.047
	world.adjustment_saturation=[.872,.862,.891][mode]
	fill_tint=[Color("a7bfdd"),Color("cedde8"),Color("c2d7ee")][mode]
	rim_tint=[Color("f1b484"),Color("f7dfc8"),Color("ffbe82")][mode]
	if strong:
		world.volumetric_fog_albedo=[Color("95aac3"),Color("cfd8da"),Color("ddd5c9")][mode]
		world.volumetric_fog_density=[.0074,.006,.0072][mode]
		world.volumetric_fog_anisotropy=.53 if dusk else .38
		world.glow_intensity=.32 if day else .42
		world.glow_hdr_threshold=1.23
		world.glow_bloom=.012
		world.ssao_radius=.68
		world.ssao_intensity=1.75
		world.ssao_light_affect=.21
		world.ssao_ao_channel_affect=.32
# Meter using known scene emitters and the existing overhead shelter ray.
# Short flashes are deliberately excluded to preserve transient contrast.
func meter(dt,cam,cover,fires):
	var p=cam.global_position
	var front=-cam.global_basis.z
	var heat=0.
	var bright=0.
	for light in fires:
		var vec=light.global_position-p
		var d2=vec.length_squared()
		if d2>180.:continue
		var lum=light.light_energy/(14.+d2*1.82)
		heat+=lum
		bright+=lum*smoothstep(.38,.93,front.dot(vec.normalized()))
	warm_glow=lerpf(warm_glow,minf(heat,1.),1.-exp(-dt*5.2))
	var sky=smoothstep(-.06,.7,front.y)*(.24 if daylight else .12)
	var ev=(1.-cover)*.41-sky-clampf(bright*.49,0.,.38)
	var target=pow(2.,ev)
	adaptation=lerpf(adaptation,target,1.-exp(-dt*(1.49 if target>adaptation else 3.34)))
	if absf(iris-adaptation)>.001:
		iris=adaptation
		world.tonemap_exposure=exposure*iris
func wind(cam,velocity,shelter,dive):
	streaks.visible=shelter>.5 and splash.emitting
	if !streaks.visible:return
	streaks.global_position=cam.global_position
	var flow=rainfall.direction.normalized()*16.-velocity
	var rush=clampf(velocity.length()*.1+dive,.0,1.)
	streaks.direction=flow.normalized()
	streaks.initial_velocity_min=.88*flow.length()
	streaks.initial_velocity_max=1.1*flow.length()
	var length_y=snappedf(.109+.245*rush,.005)
	if !is_equal_approx(streaks.mesh.size.y,length_y):streaks.mesh.size.y=length_y
func focus(title):
	lens.dof_blur_far_enabled=high and title

func setup(cam):
	cam.environment=world
	if strong:
		cam.attributes=lens
		lens.dof_blur_far_distance=7.5
		lens.dof_blur_far_transition=19.
		lens.dof_blur_amount=.055
	world.background_mode=Environment.BG_SKY
	world.sky=Sky.new()
	sky_mat.shader=preload("res://fx/front.gdshader")
	sky_mat.set_shader_parameter("clouds",preload("res://pbr/kloppenheim_07_puresky.hdr"))
	world.sky.sky_material=sky_mat
	world.sky.radiance_size=Sky.RADIANCE_SIZE_256
	world.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	world.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	world.ambient_light_color=Color("90adcf")
	world.ambient_light_sky_contribution=.31
	world.ambient_light_energy=.66
	world.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	world.tonemap_mode=night.tonemap_mode
	world.tonemap_exposure=.98
	world.fog_enabled=true
	world.fog_light_color=Color("69879f")
	world.fog_density=.0093
	world.fog_sky_affect=.22
	world.fog_light_energy=.58
	world.fog_height=1.3
	world.fog_height_density=.13
	if strong:
		world.volumetric_fog_length=60.
		world.volumetric_fog_albedo=Color("b3c1d9")
		world.volumetric_fog_density=night.volumetric_fog_density
		world.volumetric_fog_ambient_inject=night.volumetric_fog_ambient_inject
		world.volumetric_fog_sky_affect=.21
		world.volumetric_fog_temporal_reprojection_amount=.78
		world.ssr_max_steps=48
		world.ssr_fade_in=.14
		world.ssr_fade_out=1.3
		world.ssr_depth_tolerance=.41
		world.glow_enabled=true
		world.glow_intensity=night.glow_intensity
		world.glow_bloom=night.glow_bloom
		world.glow_hdr_threshold=night.glow_hdr_threshold
		world.ssao_radius=night.ssao_radius
		world.ssao_intensity=night.ssao_intensity
		for i in range(5):
			var patch=FogVolume.new()
			patch.position=Vector3(0,.8,-i*17.)
			patch.size=Vector3(22,3.,12)
			patch.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
			var mat=FogMaterial.new()
			mat.albedo=Color("93a2b3")
			mat.density=.019
			mat.edge_fade=.37
			patch.material=mat
			add_child(patch)
			lowfog.append(patch)
	add_child(moon)
	moon.rotation_degrees=Vector3(-36,146,0)
	moon.shadow_blur=1.64
	moon.light_angular_distance=.42 if strong else 0.
	moon.directional_shadow_blend_splits=true
	moon.light_color=Color("b1d6ff")
	moon.light_energy=.78
	moon.directional_shadow_max_distance=45
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.shadow_bias=.046
	moon.shadow_normal_bias=.97
	# Broad fill from the city behind the player keeps faces legible against burning wrecks.
	bounce.rotation_degrees=Vector3(-24,16,0)
	bounce.light_color=Color("f1e2d4")
	bounce.light_energy=1.09
	bounce.light_specular=.32
	bounce.light_volumetric_fog_energy=.0
	bounce.light_cull_mask=4
	add_child(bounce)
	add_child(drops)
	drops.process_material=rainfall
	drops.visibility_aabb=AABB(Vector3(-16,-24,-16),Vector3(35,30,35))
	drops.fixed_fps=0
	drops.lifetime=.89
	drops.amount=4100
	rainfall.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rainfall.emission_box_extents=Vector3(12,2.1,12)
	rainfall.direction=Vector3(.21,-1.,-.06)
	rainfall.spread=3
	rainfall.gravity=Vector3(.1,-4.,0)
	rainfall.initial_velocity_min=14.
	rainfall.initial_velocity_max=19.
	drops.draw_pass_1=BoxMesh.new()
	drops.draw_pass_1.size=Vector3(.0047,.256,.0047)
	rainfall.particle_flag_align_y=true
	drops.local_coords=false
	drops.preprocess=.84
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rain=ShaderMaterial.new()
	rain.shader=preload("res://fx/drizzle.gdshader")
	drops.material_override=rain
	add_child(streaks)
	streaks.lifetime=.32
	streaks.amount=274
	streaks.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	streaks.emission_box_extents=Vector3(3.8,2.9,3.8)
	streaks.gravity=Vector3.ZERO
	streaks.local_coords=true
	streaks.spread=2.
	streaks.mesh=BoxMesh.new()
	streaks.mesh.size=Vector3(.002,.17,.002)
	streaks.particle_flag_align_y=true
	streaks.material_override=rain
	streaks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splash)
	splash.lifetime=.218
	splash.amount=460
	splash.visibility_aabb=AABB(Vector3(-9,-2,-9),Vector3(18,4,18))
	var mat=ParticleProcessMaterial.new()
	mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents=Vector3(7,.006,7)
	mat.direction=Vector3.UP
	mat.spread=24.
	mat.initial_velocity_min=.69
	mat.initial_velocity_max=1.48
	mat.gravity=Vector3(.48,-12,0)
	mat.particle_flag_align_y=true
	splash.process_material=mat
	var bead=BoxMesh.new()
	bead.size=Vector3(.009,.035,.009)
	bead.material=rain
	splash.draw_pass_1=bead
	splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.local_coords=false
func quality(n,budget=false):
	mist=strong and n>=1 and !budget
	if strong:
		world.volumetric_fog_enabled=mist
		world.volumetric_fog_anisotropy=.34
		world.glow_enabled=n>=1 and !budget
		world.ssao_detail=.62
		world.ssao_sharpness=.76
		world.ssr_enabled=n>=1 and !budget
		world.ssao_enabled=n>=2
		high=n>=2
		world.ssil_enabled=n==4
		world.ssil_radius=2.65
		world.ssil_intensity=.78
		world.sdfgi_cascades=4
		world.sdfgi_energy=.73
		world.sdfgi_use_occlusion=true
		world.sdfgi_min_cell_size=.22 if n==4 else .32
		world.sdfgi_enabled=n>=3
		world.volumetric_fog_length=76. if n==4 else 60.
		world.ssr_max_steps=72 if n==4 else (42 if n>=2 else 24)
	else:
		world.ambient_light_energy=.63
		world.tonemap_exposure=.92
	moon.shadow_enabled=n>=1
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if n>=3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.shadow_normal_bias=.445
	moon.shadow_bias=.027
	moon.shadow_blur=1.85 if n>=2 else 1.33
	moon.directional_shadow_split_1=.098 if n>=3 else .11
	moon.directional_shadow_split_2=.26
	moon.directional_shadow_split_3=.54
	var desired=[16,115,187,226,274][n]
	if streaks.amount!=desired:streaks.amount=desired
	streaks.emitting=n>=1
	moon.directional_shadow_max_distance=21. if budget else [16,23,30,40,54][n]
	moon.light_angular_distance=.47 if strong and n>=2 else .0
	splash.emitting=n>=1
	splash.amount_ratio=[0.,.35,.8,1.,1.][n]
	rain_budget=[.212,.415,.634,.781,1.][n]
	drops.amount_ratio=rain_budget
	world.fog_density=.0053 if n>=1 and strong else .013
func update(dt,cam,reduce):
	time+=dt
	splash.global_position=Vector3(cam.global_position.x,.013,cam.global_position.z)
	drops.global_position=cam.global_position+Vector3(-2.44,7,.6)
	for i in lowfog.size():lowfog[i].position.x=5.*sin(time*.141+i)
	next_flash-=dt
	if next_flash<=0:
		next_flash=randf_range(12.,24.)
		flash=.51
		delay=1.31
	flash=maxf(0.,flash-dt)
	var energy=0.
	if flash>0 and !reduce:energy=smoothstep(.04,.33,flash)*(.36 if flash>.31 and flash<.43 else 1.)
	var pressure=.5+.31*sin(.136*time)+.19*sin(.047*time+.6)
	gust=.29+.13*sin(.77*time)+.09*sin(1.37*time)+.13*pressure
	rain_level=.36+.64*pressure
	wetness=lerpf(wetness,.46+.54*rain_level,1.-exp(-dt*(.31 if rain_level>.68 else .057)))
	drops.amount_ratio=rain_level*rain_budget
	moon.light_energy=((1.84-.68*pressure) if dusk else (1.12-.27*pressure if daylight else .64))+energy*3.71
	if !is_equal_approx(energy,last_energy):
		sky_mat.set_shader_parameter("flash",energy)
		last_energy=energy
	rainfall.direction=Vector3(gust,-1.,-.12)
	if delay>0:
		delay-=dt
		return delay<=0
	return false
