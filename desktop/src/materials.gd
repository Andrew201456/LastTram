extends RefCounted
static func set_maps(mat,sets):
	for name in sets:
		for pair in [["","diff"],["_n","nor_gl"],["_p","arm"]]:
			mat.set_shader_parameter(name+pair[0],load("res://pbr/"+name+"_"+pair[1]+".jpg"))
