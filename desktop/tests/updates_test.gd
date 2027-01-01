extends SceneTree
var d
var errors=0
var passes=0
func _initialize():call_deferred("go")
func verify(cond,what):
	if cond:passes+=1
	else:errors+=1
	print(("PASS " if cond else "FAIL ")+what)
func go():
	var action=OS.get_environment("TEST_MODE")
	d=load("res://Boot.tscn").instantiate()
	root.add_child(d)
	d.delay=9999.
	for i in 12:await process_frame
	verify(d.game.loaded and d.game.mode=="Terminal","menu ready")
	verify(d.game.delivery==d and d.game.snapshot is Dictionary,"boot wired")
	print("BOOT ",d.running," serial ",d.serial," high ",d.high_water," directory ",OS.get_user_data_dir())
	var actual=d.game.display.get_script().get_script_constant_map().get("PANEL_REVISION",710)
	print("PANEL ",actual)
	verify(d.serial==(9 if action=="patched" else 0),"expected build")
	verify(actual==(729 if action=="patched" else 720),"resource override")
	d.game.state("Settings")
	d.game.display.queue_redraw()
	for i in 4:await process_frame
	verify(d.game.display.rows.any(func(row):return row[1]=="Update"),"manual check accessible")
	if action=="stage" or action=="patched":
		var base=OS.get_environment("FEED")
		var document=FileAccess.get_file_as_bytes(base+"/latest.json")
		var parsed=d.parse(document)
		verify(!parsed.is_empty(),"manifest signature")
		if parsed.is_empty():quit(2);return
		var copy=parsed.duplicate()
		copy.version="7.2.10"
		verify(d.parse(JSON.stringify(copy).to_utf8_buffer()).is_empty(),"reject forged version")
		copy=parsed.duplicate()
		copy.sha256="f".repeat(64)
		verify(d.parse(JSON.stringify(copy).to_utf8_buffer()).is_empty(),"reject modified hash")
		verify(!d.matches(base+"/latest.json",parsed),"invalid payload rejected")
		if action=="stage":
			d.busy=true
			d.file_pending=d.ROOT+"9.test.part"
			d.staged=parsed
			d.document=document
			DirAccess.copy_absolute(base+"/"+parsed.sha256+".pck",d.file_pending)
			d.response(0,200,[],PackedByteArray())
			for i in 3000:
				if !d.busy:break
				await process_frame
			verify(d.pending=="7.2.9" and d.running=="7.2.0" and !d.busy,"staged for next launch")
		else:
			d.busy=true
			d.response(0,200,[],document)
			verify(d.pending=="" and !d.busy and d.message=="UP TO DATE","same-version no-op")
	elif action=="live":
		d.game.display.activate("Update",1)
		for k in 10000:
			if !d.busy:break
			await process_frame
		print("STATUS ",d.message," ",d.pending)
		verify(d.pending=="7.2.9","real remote staged")
	elif action=="offline":
		d.game.display.activate("Update",1)
		verify(d.requested,"manual pressed")
		d.net.cancel_request()
		d.response(1,0,[],PackedByteArray())
		verify(!d.busy and d.game.mode=="Settings","offline nonblocking")
	elif action=="rollback":
		verify(FileAccess.file_exists(d.ROOT+"9.failed"),"bad boot isolated")
	elif action=="corrupt":
		verify(!FileAccess.file_exists(d.ROOT+"9.pck"),"removed corrupt pack")
	d.game.start()
	for i in 8:await physics_frame
	verify(d.game.mode=="Street" and d.game.wave==1 and d.game.crowd.size()>0,"survival operational")
	print("RESULT ",passes," passed ",errors," failed")
	d.game.shutdown()
