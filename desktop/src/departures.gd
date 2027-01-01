extends Control
const PANEL_REVISION=729
const HEAD=preload("res://fonts/BarlowCondensed_700Bold.ttf")
const MONO=preload("res://fonts/DMMono_400Regular.ttf")
const PAPER=Color("f4eee0")
const SUN=Color("f2bd74")
const SIGNAL=Color("ff543c")
const BLACK=Color("100f0e")
const GRAY=Color("b8b8b6")
var owner_game
var rows=[]
var index=0
var shade=GradientTexture2D.new()
var keyboard=true
var dragging=false
const SLIDER=Rect2(441,858,310,38)
func slider_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if !e.pressed and dragging:
			dragging=false
			owner_game.change_option()
			return true
		if e.pressed and SLIDER.has_point(e.position):dragging=true
	elif !(e is InputEventMouseMotion):return false
	if !dragging:return false
	if e is InputEventMouseMotion and !(e.button_mask&MOUSE_BUTTON_MASK_LEFT):
		dragging=false
		owner_game.change_option()
		return false
	owner_game.files.opts.Intensity=roundi(clampf((e.position.x-SLIDER.position.x)/SLIDER.size.x,0.,1.)*100.)
	return true
var shadowed=false
var previous=Vector2.ZERO
func _ready():
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.,.26,.59,1.])
	shade.gradient.colors=PackedColorArray([Color("080b0efb"),Color("0b0c10ee"),Color("0a10174a"),Color("080c1311")])
	shade.fill_to=Vector2.RIGHT
func box(x,y,w,h,tone):
	draw_rect(Rect2(x,y,w,h),tone)
func type(s,x,y,px=25,c=PAPER,f=MONO,align=0.):
	var width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if shadowed:draw_string(f,Vector2(x-width*align+2,y+3),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,0,0,c.a*.77))
	draw_string(f,Vector2(x-width*align,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func stroke(a,b,c,width=2):draw_line(a,b,c,width,true)
func key_name(id):
	var code=owner_game.files.commands[id]
	if code<0:return "MOUSE %d"%(-code)
	return OS.get_keycode_string(code).to_upper()
func option(id,caption,x,y,width=545,h=60,extra="",enabled=true):
	var r=Rect2(x,y,width,h)
	var selected=enabled and (index==rows.size() if keyboard else r.has_point(get_local_mouse_position()))
	if enabled:rows.append([r,id])
	var bg=SUN if selected else Color("171b20cc")
	var fg=BLACK if selected else (PAPER if enabled else Color("66696c"))
	box(x,y,width,h,bg)
	var tx=x+23
	if selected:
		draw_colored_polygon(PackedVector2Array([Vector2(x+19,y+h*.5-7),Vector2(x+29,y+h*.5),Vector2(x+19,y+h*.5+7)]),BLACK)
		tx+=24
	type(caption,tx,y+h*.5+10,29,fg,HEAD)
	if extra!="":type(extra,x+width-24,y+h*.5+7,22,BLACK if selected else SUN,MONO,1.)
func select_event(e,code):
	if rows.is_empty():return
	if code==-1:
		for row in rows:
			if row[0].has_point(e.position):
				activate(row[1],1 if e.position.x>row[0].get_center().x else -1)
				return
	if code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		keyboard=true
		index=posmod(index+(1 if code in [KEY_DOWN,KEY_S] else -1),rows.size())
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT]:
		keyboard=true
		activate(rows[clampi(index,0,rows.size()-1)][1],-1 if code==KEY_LEFT else 1)
func activate(id,dir):
	var g=owner_game
	if id=="Update":
		if g.delivery:g.delivery.check()
		return
	g.play("toggle",-13)
	match id:
		"Start":
			if g.snapshot.is_empty():g.start()
			else:g.state("Confirm")
		"Reset":g.start()
		"Continue":g.start(true)
		"Settings":
			g.page=g.mode
			g.state("Settings")
		"Controls":g.state("Keys")
		"Back":g.state(g.page)
		"Done":g.state("Settings")
		"Factory":
			g.files.commands=g.files.BINDS.duplicate()
			g.files.remember()
		"Sound":g.play("clang",-9)
		"Unpause":g.state("Street")
		"Save":
			if g.save():g.message("Checkpoint saved")
			g.state("Street")
		"Home":g.menu()
		"Close":g.shutdown()
		_:
			if id in g.files.commands:g.remapping=id
			if id in g.files.opts:
				var bound=g.files.RANGE[id]
				if id=="Intensity":g.files.opts[id]=clampi(g.files.opts[id]+dir*5,0,100)
				elif id=="Anti-aliasing" and !g.weather.strong:g.files.opts[id]=0 if g.files.opts[id]==2 else 2
				else:g.files.opts[id]=wrapi(g.files.opts[id]+dir,bound[0],bound[1]+1)
				g.change_option()
func emblem(x,y,scale_factor=1.):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*scale_factor)
	box(0,0,83,63,SUN)
	type("07",41,52,63,BLACK,HEAD,.5)
	for j in 3:box(94+j*13,0,6,63,SUN)
	draw_set_transform(Vector2.ZERO,0)
func _draw():
	rows.clear()
	if !owner_game:return
	var g=owner_game
	if previous.distance_to(get_local_mouse_position())>.5:keyboard=false
	previous=get_local_mouse_position()
	if g.mode=="Loading":
		box(0,0,1920,1080,BLACK)
		emblem(888,440,1.1)
		type(g.sync_text if g.sync_text!="" else "WARMING UP" if g.spare.size()>0 else "OPENING THE LINE",960,593,24,PAPER,MONO,.5)
		return
	if g.mode=="Street":overlay(g)
	elif g.mode=="Leaving":
		box(0,0,1920,118,BLACK)
		box(0,962,1920,118,BLACK)
		type("07   /   DEPARTING",960,1026,24,SUN,MONO,.5)
	else:page(g)
	if g.report:
		box(1028,4,880,43,BLACK)
		type("V "+(g.delivery.running if g.delivery else "7.2.9"),1052,34,21,PAPER)
		type("%d FPS    %d DRAWS    %d ACTIVE    %s"%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),g.siege.alive,RenderingServer.get_current_rendering_method().to_upper()],1880,34,21,SUN,MONO,1.)
		var vram=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.
		var perf=g.adaptive
		box(1158,125,750,36,BLACK)
		type("FRAME %.1f   RENDER CPU %.1f   GPU %s ms    WORLD %d%%"%[perf.frame,perf.cpu,"%.1f"%perf.gpu if perf.gpu>0 else "N/A",roundi(100.*g.get_viewport().scaling_3d_scale)],1880,150,18,PAPER,MONO,1.)
		var prim=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		box(1228,48,680,38,BLACK)
		box(1400,87,508,37,BLACK)
		type("FRAMES >33 MS   %d    /    FRAMES-729.CSV"%g.perf.count,1880,111,18,SUN,MONO,1.)
		type("%d PRIMITIVES    %d MiB RENDERER    %d × %d"%[prim,vram,get_viewport().size.x,get_viewport().size.y],1880,74,19,PAPER,MONO,1.)
const AMBER=Color("ffb455")
func entry(id,caption,y):
	var r=Rect2(114,y,544,80)
	var hot=r.has_point(previous) if !keyboard else false
	if hot:index=rows.size()
	var selected=hot or (index==rows.size() and (keyboard or !Rect2(114,526,544,366).has_point(previous)))
	rows.append([r,id])
	var c=BLACK if selected else PAPER
	if selected:
		draw_colored_polygon(PackedVector2Array([Vector2(114,y),Vector2(659,y),Vector2(633,y+80),Vector2(114,y+80)]),AMBER)
		for j in 3:stroke(Vector2(670+j*10,y+2),Vector2(645+j*10,y+78),Color(AMBER,.8-j*.2),4)
		stroke(Vector2(557,y+40),Vector2(600,y+40),c,3)
		for d in [-1,1]:stroke(Vector2(590,y+40+d*10),Vector2(601,y+40),c,3)
	else:
		box(114,y+79,521,1,Color(PAPER,.26))
	type("0"+str(rows.size()),138,y+47,21,c if selected else SUN)
	box(186,y+28,2,24,Color(c,.4))
	type(caption,213,y+54,40,c,HEAD)
func page(g):
	if g.mode in ["Terminal","Confirm"]:
		draw_texture_rect(shade,Rect2(0,0,1920,1080),false)
		emblem(114,92,.85)
		type("NOVÝ MOST    /    CENTRAL DISTRICT",252,130,22,PAPER)
		type("LAST",105,377,190,PAPER,HEAD)
		var join=HEAD.get_string_size("LAST",HORIZONTAL_ALIGNMENT_LEFT,-1,190).x
		type("TRAM",128+join,377,190,AMBER,HEAD)
		box(116,432,51,4,SIGNAL)
		type("N I G H T   S U R V I V A L",193,442,22,PAPER)
		if g.mode=="Terminal":
			entry("Start","NEW SURVIVAL",526)
			if !g.snapshot.is_empty():entry("Continue","CONTINUE",620)
			entry("Settings","SETTINGS",526+94*rows.size())
			if !OS.has_feature("web"):entry("Close","QUIT",526+94*rows.size())
		else:
			type("Replace the current checkpoint?",115,566,26)
			entry("Reset","START OVER",620)
			entry("Home","CANCEL",714)
		for x in [116,333,550]:
			draw_circle(Vector2(x,962),8,AMBER)
			if x<550:box(x,960,217,4,AMBER)
		draw_arc(Vector2(550,962),15,0,TAU,32,AMBER,2,true)
		type("LINE 07",114,1016,20,SUN)
		type("LAST DEPARTURE   /   21:46",246,1016,20,PAPER)
		box(1496,82,322,55,Color("060c15bf"))
		draw_circle(Vector2(1526,109),7,Color(SIGNAL,.75+.25*cos(g.age*4.)))
		var ticks=int(g.age)
		var minutes=46+floori(ticks/60.)
		type("CAM 07  /  %02d:%02d:%02d"%[(21+floori(minutes/60.))%24,minutes%60,ticks%60],1552,117,21,PAPER)
		shadowed=true
		type("V "+(g.delivery.running if g.delivery else "7.2.9"),1818,1016,21,PAPER,MONO,1.)
		shadowed=false
		return
	box(0,0,1920,1080,Color("090d12eb"))
	emblem(113,81,.69)
	type("NOVÝ MOST    /    LINE 07",232,114,22,SUN)
	match g.mode:
		"Break","Lost","Won":
			type({"Break":"PAUSED","Lost":"GAME OVER","Won":"OUT OF THE CITY"}[g.mode],108,352,179,SIGNAL if g.mode=="Lost" else PAPER,HEAD)
			if g.mode=="Break":
				type(g.objective(),120,444,29,SUN)
				option("Unpause","RESUME",120,548)
				option("Save","SAVE AND RESUME",120,622)
				option("Settings","SETTINGS",120,696)
				option("Home","MAIN MENU",120,770)
				if !OS.has_feature("web"):option("Close","QUIT",120,844)
			else:
				var win=g.mode=="Won"
				type("The lights of Nový Most fade behind the rain." if win else "Line 07 fell silent.",120,456,32,PAPER)
				type("WAVE   %02d       TIME   %02d:%02d       KILLS   %02d"%[g.wave,int(g.minutes/60.),int(g.minutes)%60,g.kills],120,570,27,SUN)
				option("Reset","RESTART   /   WAVE 1",120,646)
				if !win and !g.snapshot.is_empty():option("Continue","RETRY CHECKPOINT",120,719)
				option("Home","MAIN MENU",120,792 if !win else 719)
		"Plan":plan(g)
		"Settings":
			type("SETTINGS",108,258,122,PAPER,HEAD)
			var i=0
			for name in g.files.opts:
				var n=g.files.opts[name]
				var v=str(n)
				if name=="Lighting":v=["NIGHT","OVERCAST","STORM  /  LATE PM"][n]
				if name=="Gore":v=["OFF","NORMAL","EXTREME"][n]
				if name=="Anti-aliasing":v=(["FXAA","TAA","MSAA 2X","FSR 2 QUALITY"][n] if g.weather.strong else ["OFF","OFF","MSAA 2X","OFF"][n])
				if name=="Resolution":v=["DISPLAY","1920 x 1080","2560 x 1440","3840 x 2160"][n]
				if name=="Graphics":v=["LOW","MEDIUM","HIGH","ULTRA","CINEMATIC","GTX 970"][n]
				if name in ["Lightning","Fullscreen"]:v=["OFF","ON"][n]
				if name=="Camera sway":v=["ON","OFF"][n]
				if name=="Intensity":v=str(n)+"%"
				option(name,"REDUCE CAMERA SHAKE" if name=="Camera sway" else name.to_upper(),120,283+48*i,744,44,v if name=="Intensity" else "<   "+v+"   >")
				if name=="Intensity":
					var c=SLIDER.get_center()
					var w=SLIDER.size.x*n*.01
					box(SLIDER.position.x,c.y-2,SLIDER.size.x,4,Color("58616b"))
					box(SLIDER.position.x,c.y-2,w,4,PAPER)
					draw_circle(Vector2(SLIDER.position.x+w,c.y),8,BLACK)
					draw_circle(Vector2(SLIDER.position.x+w,c.y),5,SUN)
				i+=1
			option("Back","BACK",120,912,744)
			option("Controls","KEYBOARD AND MOUSE",1013,326,739)
			option("Sound","TEST SOUND",1013,401,739)
			if g.delivery:
				var patch=g.delivery
				option("Update","CHECK FOR UPDATES",1013,476,739,60,patch.message if patch.requested else "V "+patch.running)
			type("RENDERING",1013,589,31,SUN,HEAD)
			type("Forward+   /   Vulkan" if g.weather.strong else ("WebGL 2   /   Browser" if OS.has_feature("web") else "OpenGL compatibility"),1013,633,24)
			var high=g.weather.strong and g.files.opts.Graphics in [1,2,3,4]
			type("Volumetric fog + planar reflections" if high else ("Planar reflections + shafts" if g.files.opts.Graphics else "Distance fog + surface highlights"),1013,683,24,GRAY)
			if g.files.opts.Graphics==5:type("Adaptive 70–100%   /   Native weapon view",1013,727,22,SUN)
			elif high and g.files.opts.Graphics>=2:type("SSAO   /   SSR"+("   /   SDFGI" if g.files.opts.Graphics>=3 else "")+("   /   SSIL" if g.files.opts.Graphics==4 else ""),1013,727,22,SUN)
			type("Zombies   /   pxltiger  +  OSCAR CREATIVO    CC BY 4.0",1013,920,17,GRAY)
			type("Intensity controls ambushes and dread.",1013,798,22,GRAY)
			type("Set it to 0 to disable both.",1013,831,22,GRAY)
			type("F8   /   Performance counters",1013,887,22,SUN)
			type("AK-47 DuqueCD7 / RIG BURNER    /    SHOTGUN  dreamyX    /    CC BY 4.0",1013,955,17,GRAY)
			type("ZOMBIE  David Glynch   /   Sketchfab Standard",1013,984,17,GRAY)
		"Keys":
			type("CONTROLS",108,250,109,PAPER,HEAD)
			var j=0
			for name in g.files.commands:
				option(name,{"Rifle":"AK-47   AUTO","Pistol":"MARK 23","Carbine":"CARBINE   OPTIC"}.get(name,name.to_upper()),120+855*int(j/10),305+60*(j%10),803,52,"PRESS A KEY" if name==g.remapping else key_name(name))
				j+=1
			option("Done","BACK",120,935,803)
			option("Factory","RESET CONTROLS",975,935,803)
		"Read":
			var text=g.TEXT[g.note]
			type(text[0],114,305,96,SUN,HEAD)
			var i=0
			for row in text[1].split("\n"):
				type(row,120,420+52*i,30)
				i+=1
			option("Unpause","PUT AWAY",120,910)
func dot(p):
	return Vector2(968+p.x*15.3,727+p.z*7.38)
func plan(g):
	type("EVACUATION ROUTE",108,236,91,PAPER,HEAD)
	type(g.objective(),1802,123,24,SUN,MONO,1.)
	box(777,178,382,686,Color("31383e"))
	box(440,596,1056,86,Color("31383e"))
	for s in [-1,1]:
		stroke(Vector2(968+s*27,199),Vector2(968+s*27,860),Color("898c8b"),3)
	if "switch" not in g.done:box(777,434,382,12,SIGNAL)
	for id in g.street.points:
		if id in g.done:continue
		var point=g.street.points[id]
		var p=dot(point.pos)
		if id in g.NAMES:
			var main=id==g.mission() or (id=="east" and !("east" in g.done))
			var c=SUN if main else GRAY
			draw_circle(p,10,c)
			if id!="exit" or "call" in g.done:
				var name={"east":"EAST DEPOT","west":"HOSPITAL","call":"TRAM 07","exit":"BOARD","switch":"BARRICADE"}[id]
				var end=p+Vector2(90,0) if id!="west" else p-Vector2(90,0)
				stroke(p,end,c)
				type(name,end.x+(10 if id!="west" else -10),end.y+8,23,c,MONO,0 if id!="west" else 1)
		elif point.supply:box(p.x-5,p.y-5,10,10,PAPER)
	var here=dot(g.hero.position)
	draw_circle(here,14,Color("52e1cd"))
	stroke(here,here+Vector2.UP.rotated(-g.yaw)*32,Color("52e1cd"),6)
	type("NORTH   ^",122,359,23,GRAY)
	type("TEAL   YOU       GOLD   OBJECTIVE       WHITE   SUPPLIES",1797,963,22,GRAY,MONO,1.)
	option("Unpause","CLOSE MAP",120,920,462)
func overlay(g):
	if g.pain>0. and g.hit_dir.length()>.1:
		var az=g.hit_dir.angle()
		draw_arc(Vector2(960,540),193,az-.29,az+.29,20,Color(SIGNAL,g.pain),5.,true)
	if g.life<25:
		draw_arc(Vector2(81,957),25,0.,TAU,32,Color(SIGNAL,.44+.38*sin(g.age*7.)),3.,true)
	if g.arms.weight<.92:
		draw_circle(Vector2(960,540),2.,PAPER)
		for a in 4:
			var v=Vector2.RIGHT.rotated(a*PI/2)
			var d=(9.+absf(g.arms.spring_pos.z)*164.+minf(g.hero.velocity.length(),6.)*1.6)*(1.-g.arms.weight*.7)
			stroke(Vector2(960,540)+v*d,Vector2(960,540)+v*(d+8.),PAPER,2.4)
	if g.indicator>0.:
		var remain=g.indicator/(.25 if g.fatal else (.205 if g.critical else .168))
		var opacity=smoothstep(.0,.54,remain)
		var hue=SIGNAL if g.fatal else (SUN if g.critical else PAPER)
		var inside=9.+smoothstep(.65,1.,remain)*8.
		var outside=inside+(19. if g.fatal else 12.)
		var center=Vector2(960,540)
		for j in 4:
			var v=Vector2.RIGHT.rotated(j*PI/2+PI/4.)
			stroke(center+v*inside,center+v*outside,Color(0,0,0,.68*opacity),5.2)
			stroke(center+v*inside,center+v*outside,Color(hue,opacity),3.3 if g.fatal else 2.45)
			if g.critical:stroke(center+v*(outside+4.),center+v*(outside+10.),Color(PAPER,opacity),2.6)
	shadowed=true
	var director=g.siege
	var rest=director.rest
	box(52,54,4,91,SIGNAL)
	box(164,57,1,80,Color("d9d2c977"))
	for j in 4:
		stroke(Vector2(182+j*11,63),Vector2(189+j*11,51),SIGNAL if j<mini(g.wave,4) else Color("ffffff55"),4)
	type("WAVE",80,76,21,PAPER)
	type("%02d"%g.wave,76,144,82,SIGNAL,HEAD)
	type("%02d  ALIVE"%director.alive,182,101,32,PAPER,HEAD)
	type("%02d  INBOUND"%director.pending,182,132,19,GRAY)
	type("EXTRACTION   /   "+key_name("Map")+"   MAP",1861,75,18,SUN,MONO,1.)
	type(g.objective(),1861,111,29,PAPER,HEAD,1.)
	if g.remaining>0:box(1541,127,320*(1.-g.remaining/48.),3,SUN)
	if director.title>0.:
		var t=3.15-director.title
		var alpha=smoothstep(.0,.31,t)*smoothstep(.0,.65,director.title)
		var dy=17.*(1.-smoothstep(.0,.44,t))
		type("WAVE  %02d"%g.wave,960,282+dy,98,Color(PAPER,alpha),HEAD,.5)
		var length=174.*smoothstep(.0,.66,t)
		box(960-length,303,length*2,4,Color(SIGNAL,alpha))
		type("I N F E C T E D    /    %02d"%director.round_size,960,340,19,Color(PAPER,alpha),MONO,.5)
	elif rest>0:
		type("WAVE CLEARED",960,193,23,SUN,MONO,.5)
		type("NEXT WAVE   %02d"%ceili(rest),960,256,57,PAPER,HEAD,.5)
		box(788,276,344,3,Color("14182199"))
		box(788,276,344.*rest/9.,3,SIGNAL)
	elif director.alive<=2 and director.pending==0:
		for z in g.crowd:
			if z.hp<=0:continue
			var dir=z.position-g.hero.position
			var v=Vector2(dir.x,dir.z).normalized().rotated(g.yaw)
			var pos=Vector2(960,540)+v*Vector2(827,395)
			if !g.eye.is_position_in_frustum(z.position+Vector3.UP) or dir.length()>9:
				draw_circle(pos,6,SIGNAL)
				type("%dm"%ceili(dir.length()),pos.x,pos.y+30,17,PAPER,MONO,.5)
	if g.remaining<=0:
		var name=g.mission()
		var vec=g.street.points[name].pos-g.eye.global_position
		var dir=wrapf(atan2(vec.x,-vec.z)+g.yaw,-PI,PI)
		var x=960+clampf(dir*225,-287,287)
		box(x-53,59,106,38,Color("080e12cc"))
		type("%d m"%ceili(vec.length()),x,86,22,SUN,MONO,.5)
		draw_colored_polygon(PackedVector2Array([Vector2(x-8,98),Vector2(x+8,98),Vector2(x,108)]),SUN)
	if g.target!="":
		box(647,639,626,62,Color("060c10df"))
		type("[ "+key_name("Interact")+" ]   "+g.street.points[g.target].name,960,680,24,SUN,MONO,.5)
	elif g.fade>0:
		box(435,804,1050,54,Color("060c10c4"))
		type(g.tip,960,839,23,PAPER,MONO,.5)
	var a=g.arms
	if a.timer>0.:
		box(903,773,114,3,Color("14171dbb"))
		box(903,773,114*clampf(a.clock_reload,0.,1.),3,SUN)
	if a.timer>0 or !a.loaded[a.slot]:
		var reload_text="RELOADING"
		if a.timer>0 and a.slot==a.SG:
			reload_text="LOADING   %d / %d"%[a.loaded[a.SG],a.GUNS[a.SG].capacity]
			if a.fed==a.feed_count:reload_text="CYCLING" if a.empty else "READYING"
		type(reload_text if a.timer>0 else ("RELOAD   "+key_name("Reload") if a.pockets[a.slot] else "SWITCH WEAPON"),960,762,28,SUN,HEAD,.5)
	box(53,954,27,7,SIGNAL)
	box(63,944,7,27,SIGNAL)
	type("%d"%g.life,98,976,65,PAPER if g.life>=25 else SIGNAL,HEAD)
	type("%s  ×%d      %s  %d%%"%[key_name("Bandage"),g.bandages,key_name("Lamp"),int(g.charge)],223,963,21,PAPER)
	for k in 5:
		box(55+71*k,990,67,9,Color("121518bb"))
		box(55+71*k,990,67*clampf(g.life/20.-k,0.,1.),9,PAPER if g.life>30 else SIGNAL)
	box(55,1011,3.5*g.stamina,3,SUN)
	type(a.GUNS[a.slot].model+"   /   "+["AUTO","SEMI","PUMP","AUTO"][a.slot],1861,926,21,SUN,MONO,1.)
	var jump=clampf(a.cooldown/.1,0.,1.)
	type("%02d"%a.loaded[a.slot],1740,1003-jump*7.,80,SIGNAL if a.loaded[a.slot]<6 else PAPER.lerp(SUN,jump),HEAD,1.)
	var count=a.GUNS[a.slot].capacity
	for k in count:
		var step=213./count
		box(1648+k*step,1017,step*.68,6,SUN if k<a.loaded[a.slot] else Color("ffffff4c"))
	box(1757,954,3,49,SIGNAL)
	type("%03d"%a.pockets[a.slot],1861,996,36,PAPER,MONO,1.)
	shadowed=false
