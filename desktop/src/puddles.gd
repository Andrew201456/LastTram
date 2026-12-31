extends RefCounted
# Project the reflected camera, including its roll, into a sparse second pass.
# Keep the LAST projection between refreshes so the surface stays world-locked.
const MASK=512
var buffer:SubViewport
var mirror:Camera3D
var wet=ShaderMaterial.new()
var wait=0.
var level=0
var initialized=false
var elapsed=.3
var previous=Transform3D.IDENTITY
var zoom=0.
var environment=Environment.new()
func prepare(street,eye):
	if DisplayServer.get_name()=="headless":return
	for mesh in street.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override==wet:continue
		if mesh.is_in_group("mirror") or mesh.mesh is QuadMesh or mesh.is_in_group("glass"):
			mesh.layers|=MASK
	for label in street.find_children("*","Label3D",true,false):label.layers|=MASK
	buffer=SubViewport.new()
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	buffer.gui_disable_input=true
	buffer.positional_shadow_atlas_size=0
	buffer.use_occlusion_culling=false
	buffer.mesh_lod_threshold=4.
	street.add_child(buffer)
	mirror=Camera3D.new()
	mirror.cull_mask=MASK
	mirror.near=.11
	mirror.far=82.
	mirror.environment=environment
	environment.background_mode=Environment.BG_SKY
	environment.sky=eye.environment.sky
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("abb2b9")
	environment.ambient_light_energy=.55
	environment.fog_enabled=true
	environment.fog_density=.018
	buffer.add_child(mirror)
	mirror.current=true
	wet.set_shader_parameter("reflection",buffer.get_texture())
func quality(n):
	if level==n and initialized:return
	initialized=true
	level=n
	wet.set_shader_parameter("detailed",n>=1)
	wet.set_shader_parameter("reflecting",false)
	wait=0.
	elapsed=.3
	if buffer:buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
func refresh(dt,eye):
	if !buffer or level==0:return
	var x=eye.global_transform
	wait-=dt
	elapsed+=dt
	if wait>0.:return
	if elapsed<.22 and absf(zoom-eye.fov)<.07 and x.origin.distance_squared_to(previous.origin)<.0004 and x.basis.z.dot(previous.basis.z)>.999997 and x.basis.y.dot(previous.basis.y)>.999997:return
	elapsed=0.
	previous=x
	zoom=eye.fov
	wait=[0.,.115,.067,.042,.025][level]
	var size=eye.get_viewport().get_visible_rect().size
	var width=[0,320,480,640,848][level]
	var target=Vector2i(width,maxi(2,roundi(size.y*width/maxf(size.x,1.))))
	if buffer.size!=target:buffer.size=target
	environment.fog_light_color=eye.environment.fog_light_color
	x.origin.y=-x.origin.y
	var flip=Vector3(1,-1,1)
	x.basis=Basis(x.basis.x*flip,-x.basis.y*flip,x.basis.z*flip)
	mirror.global_transform=x
	mirror.fov=eye.fov
	var projection=Projection.create_perspective(zoom,float(target.x)/target.y,mirror.near,mirror.far)
	wet.set_shader_parameter("reflected_camera",projection*Projection(x.affine_inverse()))
	wet.set_shader_parameter("reflecting",true)
	buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
