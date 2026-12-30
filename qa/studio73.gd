extends SceneTree
var hero=CharacterBody3D.new()
var eye=Camera3D.new()
var crowd=[]
var minutes=0.
var walk=0.
var bank=0.
var low=false
var life=100.
var sprint_blend=0.
var files={"opts":{"Camera sway":1.,"FOV":72}}
var arms=preload("res://src/arsenal.gd").new()
var effects=preload("res://src/effects.gd").new()
func held(_key):return false
func play(_name,_volume,_pitch=1.):pass
func noise(_name,_pos,_volume,_pitch=1.):pass
func line(_from,_to,_mask):return {}
func _initialize():call_deferred("go")
func go():
	root.add_child(hero)
	hero.add_child(eye)
	root.add_child(effects)
	eye.near=.035
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("475662")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cedef2")
	env.ambient_light_energy=1.
	eye.environment=env
	for v in [Vector3(-38,-40,0),Vector3(-24,135,0)]:
		var light=DirectionalLight3D.new()
		light.rotation_degrees=v
		light.light_energy=2.
		root.add_child(light)
	var a=arms
	eye.add_child(a)
	a.mount(self)
	var optic=load("res://src/optic.gd").new()
	root.add_child(optic)
	optic.setup(self)
	for slot in [0,2]:
		a.slot=slot
		a.reset()
		a.loaded[slot]-=1
		a.reload()
		for i in 152:
			if slot==2 and i>80:break
			minutes=i/60.
			a.update(1./60.,Vector2.ZERO,false)
			a.animate(0.)
			if i in [0,1,2,20,25,29,39,47,63,82,103,116,125,133,145,151] or OS.get_environment("ALL")=="1":
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				img.save_png(OS.get_environment("SHOTS")+"%d-%03d.png"%[slot,i])
				print(slot," ",i," ",optic.target.size)
	print("Complete ",a.loaded,a.pockets)
	quit()
