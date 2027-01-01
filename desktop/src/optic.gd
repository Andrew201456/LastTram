extends TextureRect
var lens=Camera3D.new()
var target=SubViewport.new()
var rain_finish=ShaderMaterial.new()
var surfaces=[]
var drops_active=false
var rain=.55
var softbox=[]
var game
func wet_surfaces(enable):
	if drops_active==enable:return
	drops_active=enable
	for surface in surfaces:
		if is_instance_valid(surface):surface.material_overlay=rain_finish if enable else null

func setup(g):
	game=g
	rain_finish.shader=preload("res://fx/dewdrops.gdshader")
	for rig in [g.arms.akm,g.arms.shotgun,g.arms.sidearm,g.arms.carbine]:
		for m in rig.find_children("*","MeshInstance3D",true,false):
			if !m.mesh or m.material_overlay or !m.visible or m==g.arms.carbine.lens:continue
			if m.get_parent()==g.arms.akm.mag:continue
			var mat=m.get_active_material(0)
			if mat is BaseMaterial3D and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:surfaces.append(m)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	size=Vector2(1920,1080)
	target.transparent_bg=true
	target.gui_disable_input=true
	target.positional_shadow_atlas_size=0
	target.use_occlusion_culling=false
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(target)
	target.add_child(lens)
	lens.current=true
	lens.near=.012
	lens.far=3.
	lens.cull_mask=2
	g.eye.cull_mask&=~2
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4d6ee")
	env.ambient_light_energy=.75
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.94
	# Sample the same prefiltered environment behind the transparent weapon pass.
	env.sky=g.weather.world.sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.32
	for side in [-1,1]:
		var soft=OmniLight3D.new()
		soft.light_cull_mask=2
		soft.layers=2
		soft.light_color=Color("c1dcff" if side<0 else "ffdab2")
		soft.light_energy=(1.82 if side<0 else .79)*g.arms.tune.fill_strength
		soft.omni_range=2.2
		soft.light_specular=.28
		soft.light_volumetric_fog_energy=0.
		soft.position=Vector3(.63*side,.61,-.41 if side<0 else -.82)
		g.eye.add_child(soft)
		softbox.append(soft)
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	lens.environment=env
	texture=target.get_texture()
	process_priority=80
func _process(_dt):
	visible=game.arms.is_visible_in_tree()
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if !visible:return
	var extent=Vector2i(get_viewport().get_visible_rect().size*get_viewport().get_stretch_transform().get_scale())
	if extent.x>0 and extent.y>0 and target.size!=extent:target.size=extent
	if drops_active:
		rain=lerpf(rain,game.weather.wetness*game.wind_mix,1.-exp(-_dt*.62))
		rain_finish.set_shader_parameter("coverage",rain)
	var sky=game.weather
	var heat=sky.warm_glow
	var tuning=game.arms.tune
	var night=!sky.daylight
	lens.environment.ambient_light_color=sky.fill_tint
	lens.environment.ambient_light_energy=(.74 if night else .76)*(.87+.13*game.wind_mix)
	lens.environment.tonemap_exposure=(.963 if night else .985)*lerpf(1.,sky.iris,.57)
	softbox[0].light_color=sky.fill_tint
	softbox[0].light_energy=(1.34 if night else 1.57)*tuning.fill_strength
	softbox[1].light_color=sky.rim_tint.lerp(Color("ff7628"),heat)
	softbox[1].light_energy=((.46 if night else .81)+heat*1.97)*tuning.fill_strength
	lens.fov=lerpf(tuning.fov,tuning.aim_fov,game.arms.weight)
	lens.global_transform=game.eye.global_transform
