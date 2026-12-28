extends RefCounted
# Project-owned blocks of raw little-endian arrays. ArrayMesh LODs share skin weights.
static func block(f,kind,stride):
	var size=f.get_32()
	assert(size%stride==0 and size<=16000000)
	var data=PackedByteArray()
	data.resize(8)
	data.encode_u32(0,kind)
	data.encode_u32(4,size/stride)
	data.append_array(f.get_buffer(size))
	return bytes_to_var(data)
static func read(k):
	var path="res://models/Civil%d.bin"%k
	if !FileAccess.file_exists(path):path="res://models/Civil1.bin"
	var f=FileAccess.open(path,FileAccess.READ)
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=block(f,TYPE_PACKED_VECTOR3_ARRAY,12)
	a[Mesh.ARRAY_NORMAL]=block(f,TYPE_PACKED_VECTOR3_ARRAY,12)
	a[Mesh.ARRAY_TEX_UV]=block(f,TYPE_PACKED_VECTOR2_ARRAY,8)
	a[Mesh.ARRAY_COLOR]=block(f,TYPE_PACKED_COLOR_ARRAY,16)
	a[Mesh.ARRAY_BONES]=block(f,TYPE_PACKED_INT32_ARRAY,4)
	a[Mesh.ARRAY_WEIGHTS]=block(f,TYPE_PACKED_FLOAT32_ARRAY,4)
	a[Mesh.ARRAY_INDEX]=block(f,TYPE_PACKED_INT32_ARRAY,4)
	var lod={}
	for threshold in [.008,.024,.062]:lod[threshold]=block(f,TYPE_PACKED_INT32_ARRAY,4)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lod)
	return mesh
