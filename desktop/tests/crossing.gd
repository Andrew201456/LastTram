extends SceneTree
# Automated player. Steer through the street using the controller and normal combat raycasts.
var g
var max_alive=0
var active=0
var seen={}
func _initialize():call_deferred("go")
func face(p):
	var v=p-g.eye.global_position
	g.pitch=atan2(v.y,Vector2(v.x,v.z).length())
	g.yaw=atan2(-v.x,-v.z)
func go():
	if !"qa" in OS.get_cmdline_user_args():
		quit(2)
		return
	seed(7942)
	g=load("res://Square.tscn").instantiate()
	root.add_child(g)
	g.files.commands=g.files.BINDS.duplicate()
	g.start()
	g.siege.random.seed=7942
	var nav=[[2,6,"ammo1"],[0,-12,""],[-24.4,-12,"west"],[-16,-13.6,"aid4"],[0,-12,""],[24.35,-12,"east"],[10,-12,""],[0,-12,""],[0,-27,""],[-2.42,-27.65,"ammo6"],[-2.19,-34.85,"switch"],[0,-45,""],[-.36,-54.4,"call"],[-.36,-54.4,"wait"],[-2.29,-60.25,"exit"]]
	var ok=true
	for pt in nav:
		var arriving=Vector3(pt[0],0,pt[1])
		var key=pt[2]
		var success=false
		for i in 4800:
			await physics_frame
			if g.mode!="Street":break
			g.keys.clear()
			if g.life<66 and g.bandages>0:g.actions.append("Bandage")
			var nearest=null
			var distance=15.
			var alive=0
			var hunt=0
			for e in g.crowd:
				if e.hp<=0:continue
				seen[e.serial]=e.bones.get_bone_count()
				alive+=1
				if e.status=="Hunt":hunt+=1
				var d=e.position.distance_to(g.hero.position)
				if d<distance and !g.line(g.eye.global_position,e.position+Vector3.UP*1.41,1):
					nearest=e
					distance=d
			max_alive=maxi(max_alive,alive)
			active=maxi(active,hunt)
			var w=g.arms
			if nearest:
				face(nearest.position+Vector3.UP*(1.654 if distance>1.82 else 1.41))
				g.keys[-2]=true
				if !w.loaded[w.slot] and !w.pockets[w.slot]:
					if w.loaded[1-w.slot]+w.pockets[1-w.slot]>0:w.switch_to(1-w.slot)
					else:g.actions.append("Strike")
				if w.timer>0 and distance<3. and w.loaded[1-w.slot]>6:w.switch_to(1-w.slot)
				g.keys[-1]=true
				continue
			if w.loaded[w.slot]<12:w.reload()
			if key=="wait":
				if g.remaining<=0:
					success=true
					break
				continue
			if g.hero.position.distance_to(arriving)<.42:
				if key!="":
					face(g.street.points[key].pos)
					await physics_frame
					if g.target!=key:
						print("WRONG TARGET ",g.target," wanted ",key)
						break
					g.actions.append("Interact")
					await physics_frame
					if key not in g.done and g.mode!="Leaving":break
					if key=="switch":
						for j in 113:await physics_frame
				success=true
				break
			var trail=g.street.path(g.hero.position,arriving)
			var ahead=arriving
			if trail.size()>2:ahead=Vector3(trail[1].x,0,trail[1].y)
			face(ahead+Vector3.UP*1.6)
			g.keys[KEY_W]=true
			if i>220 and i%180<36:g.keys[KEY_D]=true
		print("REACHED " if success else "BLOCKED ",pt," xyz ",g.hero.position," hp ",g.life," ammo ",g.arms.loaded," frags ",g.kills," mode ",g.mode)
		if !success:
			ok=false
			break
	if g.mode=="Leaving":
		for j in 255:await physics_frame
	var correct=true
	for n in seen.values():
		if n!=19:correct=false
	print("Run complete ",g.mode=="Won" and ok," / seconds ",g.minutes," / observed ",seen.size()," / max alive ",max_alive," / largest chase ",active," / all 19 ",correct)
	g.shutdown()
