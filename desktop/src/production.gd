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
	var bytes:PackedByteArray
	if id=="ak47" and !FileAccess.file_exists(path):
		bytes=preload("res://src/field_content.gd").ak
	elif id=="fps_animated_carbine" and !FileAccess.file_exists(path):
		bytes=preload("res://src/field_content.gd").model
	elif FileAccess.file_exists(path):
		bytes=FileAccess.get_file_as_bytes(path)
	else:
		# Compressed solely for transport. The original GLB is restored before import.
		bytes=FileAccess.get_file_as_bytes(path+".gz").decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP)
	var result=doc.append_from_buffer(bytes,"res://production/",state,64)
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
	elif id in ["pxl","oscar"]:
		# Use the actual diffuse/specular-glossiness PNGs rather than the
		# importer's converted metallic approximation for the second model.
		var pbr=ShaderMaterial.new()
		pbr.shader=preload("res://fx/infected75.gdshader")
		pbr.set_shader_parameter("spec_gloss",id=="oscar")
		var maps=["diffuse_map","spec_map","normal_map"] if id=="oscar" else ["diffuse_map","orm_map","emission_map","normal_map"]
		var bin_start=28+bytes.decode_u32(12)
		for j in maps.size():
			var texture=state.images[j]
			if id=="oscar":
				var desc=state.json
				var view=desc.bufferViews[int(desc.images[j].bufferView)]
				var begin=bin_start+int(view.get("byteOffset",0))
				var img=Image.new()
				if img.load_png_from_buffer(bytes.slice(begin,begin+int(view.byteLength)))!=OK:
					push_error("Missing embedded map "+maps[j])
					return null
				if img.get_format()==Image.FORMAT_LA8:img.convert(Image.FORMAT_RGBA8)
				img.generate_mipmaps()
				texture=ImageTexture.create_from_image(img)
			pbr.set_shader_parameter(maps[j],texture)
		for m in root.find_children("*","MeshInstance3D",true,false):
			m.layers=5
			m.material_override=pbr
			m.custom_aabb=AABB(Vector3(-175,-125,-182),Vector3(350,365,364))
	else:
		for m in root.find_children("*","MeshInstance3D",true,false):
			m.layers=2
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.ignore_occlusion_culling=true
			m.extra_cull_margin=10.
	for player in root.find_children("*","AnimationPlayer",true,false):
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if id=="akm_fps_animation":return root
	var scene=PackedScene.new()
	if scene.pack(root)==OK:cache[id]=scene
	return root
static func binds(mesh):
	var arr=[]
	arr.resize(mesh.skin.get_bind_count())
	for i in arr.size():
		arr[mesh.skin.get_bind_bone(i)]=mesh.skin.get_bind_pose(i).affine_inverse()
	return arr
