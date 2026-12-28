extends RefCounted
static func coating(vehicle=false,burned=false,tint=Vector3.ONE):
	var m=ShaderMaterial.new()
	m.shader=preload("res://fx/precision.gdshader")
	m.set_shader_parameter("vehicle",vehicle)
	m.set_shader_parameter("burned",burned)
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("steel",preload("res://pbr/metal_plate_02_diff.jpg"))
	m.set_shader_parameter("relief",preload("res://pbr/metal_plate_02_nor_gl.jpg"))
	m.set_shader_parameter("pbr",preload("res://pbr/metal_plate_02_arm.jpg"))
	m.set_shader_parameter("leather",preload("res://pbr/fabric_leather_01_diff.jpg"))
	m.set_shader_parameter("leather_n",preload("res://pbr/fabric_leather_01_nor_gl.jpg"))
	m.set_shader_parameter("weave",preload("res://pbr/cloth_diff.jpg"))
	m.set_shader_parameter("weave_n",preload("res://pbr/cloth_nor_gl.jpg"))
	return m
