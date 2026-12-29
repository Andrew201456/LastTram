extends RefCounted
# GLBs are kept as files. Do not send through the editor scene optimiser.
static var cache={}
static func instance(id):
	if cache.has(id):return cache[id].instantiate()
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	doc.texture_map_mode=0
	state.handle_binary_image=3 # embed as uncompressed
	var path="res://production/"+id+".glb"
	var result=doc.append_from_buffer(FileAccess.get_file_as_bytes(path),"res://production/",state,64)
	if result!=OK:
		push_error("GLB load failed %s, error %s"%[path,result])
		return null
	var root=doc.generate_scene(state,60.,false,false)
	for tex in state.images:
		var img=tex.get_image()
		if img and not img.has_mipmaps():
			img.generate_mipmaps()
			tex.set_image(img)
	for mat in state.materials:
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if id=="zombie":
		# All exported UV sets are identical. KHR_materials_specular uses texture alpha.
		var pbr=ShaderMaterial.new()
		pbr.shader=preload("res://fx/deadman.gdshader")
		pbr.resource_name="deadman"
		for i in 5:pbr.set_shader_parameter(["base_map","mr_map","emit_map","n_map","spec_map"][i],state.images[i])
		for m in root.find_children("*","MeshInstance3D",true,false):
			m.material_override=pbr
			m.layers=5
			m.custom_aabb=AABB(Vector3(-3,-6,-3),Vector3(6,9,6))
	else:
		var corrected
		for m in root.find_children("*","MeshInstance3D",true,false):
			m.layers=2
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.ignore_occlusion_culling=true
			m.extra_cull_margin=10.
			if id=="animated_fps_m4a4":
				m.visible=m.mesh.surface_get_material(0).resource_name=="weapon_rif_m4a4"
				if m.visible:
					# Only the receiver and magazine are authored in inverted 1/10000 units.
					# Adapt their attachment space on a private Skin, never write vertex buffers.
					if not corrected:
						corrected=m.skin.duplicate()
						for j in corrected.get_bind_count():
							if corrected.get_bind_bone(j) in [109,111]:
								corrected.set_bind_pose(j,corrected.get_bind_pose(j)*Transform3D(Basis.from_scale(Vector3.ONE*-.0001),Vector3.ZERO))
					m.skin=corrected
					m.custom_aabb=AABB(Vector3(-3,-3,-3),Vector3.ONE*6.)
	for player in root.find_children("*","AnimationPlayer",true,false):
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var scene=PackedScene.new()
	if scene.pack(root)==OK:cache[id]=scene
	return root
static func binds(mesh):
	var arr=[]
	arr.resize(mesh.skin.get_bind_count())
	for i in arr.size():
		arr[mesh.skin.get_bind_bone(i)]=mesh.skin.get_bind_pose(i).affine_inverse()
	return arr
