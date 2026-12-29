extends RefCounted
const Form=preload("res://src/foundry.gd")
var lights=Form.new()
var panels=ShaderMaterial.new()
var vine=Form.new()
var dice=RandomNumberGenerator.new()
func _init():
	dice.seed=15776
	panels.shader=preload("res://fx/lamps.gdshader")
	# Upper atlas contains blinds and curtains. Lower strip is the sign diffuser.
	var img=Image.create_empty(128,256,false,Image.FORMAT_L8)
	for y in 128:
		for x in 128:
			var curtain=1.-.49*smoothstep(29.,55.,absf(x-63.)+.106*y)
			var slat=.34 if y<71 and y%7<2 else 1.
			var shade=.31+.64*exp(-Vector2(x-60,y-38).length_squared()/3600.)
			img.set_pixel(x,y,Color.WHITE*curtain*slat*shade)
			var led=1. if x%16<11 and y>24 and y<102 else .08
			img.set_pixel(x,y+128,Color.WHITE*led)
	img.generate_mipmaps()
	panels.set_shader_parameter("emission_map",ImageTexture.create_from_image(img))
func quad(p,w,h,tone,strip=false):
	var base=lights.vert.size()
	var level=.5 if strip else 0.
	for c in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		lights.put(p+Vector3((c.x-.5)*w,(.5-c.y)*h,0),Vector3.BACK,tone,Vector2(c.x,level+.003+.49*c.y))
	lights.idx.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
func window(f,x,y,lit,style):
	f.block(Vector3(x,y+1.66,-.018),Vector3(.069,2.13,.061),"393c39",Vector3.ZERO,.89)
	for side in [-1,1]:
		f.block(Vector3(x+side*.584,y+.365,.216),Vector3(.146,.19,.3),"867e70",Vector3(-.32,0,0))
		if lit:quad(Vector3(x+side*.319,y+1.66,-.041),.56,2.,Color(["ffc080","ff9951","bfd4df"][style]))
		if style==1:f.bar(Vector3(x,y+3.18,.19),Vector3(x+side*.95,y+2.86,.19),.115,"bdb5a8")
	if style==2:f.block(Vector3(x,y+2.98,.119),Vector3(1.94,.09,.63),"a99e8e")
func details(f,facade,cap,ruin):
	var tint=Color("f38e54" if dice.randf()<.5 else "92d7ca")
	for side in [-1,1]:
		for i in 2:quad(Vector3(side*(4.18+i*.9),3.61,.359),.87,.082,tint,true)
	if !ruin:
		f.block(Vector3(0,cap+.22,.04),Vector3(12.05,.14,1.3),"938a7b")
		if dice.randf()>.45:
			var tip=Vector3(dice.randf_range(-4.3,4.3),cap+1.42,-1.92)
			f.ringbody(tip,[[0.,1.24,1.24],[1.5,1.09,1.09],[1.64,1.34,1.34],[2.,.91,.91],[3.17,.42,.42],[5.9,.059,.059]],"3a5756",0.,8)
			for i in 8:
				var radial=Vector3(cos(i*PI/4.),0,sin(i*PI/4.))
				f.bar(tip+radial*1.35+Vector3.UP*1.64,tip+radial*.43+Vector3.UP*3.17,.065,"74807b",.91)
				f.bar(tip+radial*.43+Vector3.UP*3.17,tip+Vector3.UP*6.,.052,"74807b",.91)
			f.drum(tip+Vector3.UP*6.,.067,1.85,"493a31")
			f.egg(tip+Vector3.UP*5.82,Vector3.ONE*.245,"c39551")
	# Each leaf is folded along the midrib, with a different normal on each half.
	for j in 4:
		var x=dice.randf_range(-5.4,5.4)
		var y=4.22+3.26*dice.randi_range(0,1)
		for strand in 6:
			var u=x+dice.randf_range(-.59,.59)
			for n in dice.randi_range(5,24):
				var center=Vector3(u+.13*sin(.41*n+j),y-.107*n,.56+dice.randf()*.18)
				var tilt=Basis.from_euler(Vector3(dice.randf_range(-.92,.1),dice.randf_range(-.9,.9),dice.randf_range(-1.,1.)))
				var hue=Color(["344329","596331","25382c","48553a"][dice.randi()%4])
				var scale=dice.randf_range(.067,.162)
				for s in [-1,1]:
					var k=vine.vert.size()
					var normal=tilt*Vector3(.32*s,0.,1.).normalized()
					for point in [Vector3.UP,Vector3(s*.82,.26,-.32),Vector3.DOWN*1.29]:
						vine.put(center+tilt*point*scale,normal,hue,Vector2(point.x,point.y))
					vine.idx.append_array(PackedInt32Array([k,k+1,k+2] if s==1 else [k,k+2,k+1]))
	var ivy=StandardMaterial3D.new()
	ivy.vertex_color_use_as_albedo=true
	ivy.vertex_color_is_srgb=true
	ivy.roughness=.76
	ivy.cull_mode=BaseMaterial3D.CULL_DISABLED
	vine.show(facade,ivy).visibility_range_end=42.
	vine=Form.new()
	var glazing=lights.show(facade,panels,false)
	glazing.add_to_group("glass")
	lights=Form.new()
