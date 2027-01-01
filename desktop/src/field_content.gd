extends RefCounted
# Signed patch pins each original asset and its transport blocks.
const LOCAL="res://production/fps_animated_carbine.glb"
const ORIGIN="https://raw.githubusercontent.com/Andrew201456/LastTram/windows/updates/desktop72/assets/"
const HASH="c2c946ad48f65bedb8a6c2a055b658788c492d6dd238ccdae990ef83a4b7e61c"
const BLOCKS=["e7f38bce00681aefe4aea7b2ace9c98dda111298cc0e1ea2225357178116a52a","ab0145fed2a8dd52d83c7003a50fec22c2b9a35188355a9bae114c1e5d968b4a"]
const SIZE=11686902
const DIR="user://field/"
const RIFLE="res://production/ak47.glb"
const RIFLE_HASH="cf8406ff5b26b734fad164c671240e01ed96600d5bcd29618705ffef0604d642"
const RIFLE_PARTS=[["23fdbd334968341f63ec396964d274ff81812ed71ec7b068684f50f0098ec114", 11940000], ["032ebd72ac1b8a5c06d2640fd908b9d85e9369495355065a6de41d1a233c68e5", 11940000], ["2a5b2ddd48d6316c9be090b0c1375b22804232ac83a60bdecdc789e54ec0d43b", 11940000], ["ede49718c1152d3e78b4d1f747763b82be6c0be5d93e73f62e029be7912ba85c", 11940000], ["8f09108dac5bc6ada6dcf1469a21556ff074f07d9f310a408405d26ddf6e24d4", 11940000], ["222a581ccfb67caa2957979c9a2af31d4060470b854f93740cb2f0114c397b7c", 11940000], ["74e646edccd94772636f2c2764e1cc76094b6f2510d282d87eb45ca117511634", 8928892]]
static var ak=PackedByteArray()
static func rifle_ready():
	return FileAccess.file_exists(RIFLE) or !ak.is_empty()
static var model=PackedByteArray()
static func available():
	return FileAccess.file_exists(LOCAL) or !model.is_empty()
static func matches(data,expected):
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()==expected
static func cached(id,size):
	var path=DIR+id
	if !FileAccess.file_exists(path):return PackedByteArray()
	var f=FileAccess.open(path,FileAccess.READ)
	if !f or f.get_length()!=size:return PackedByteArray()
	var block=f.get_buffer(size)
	return block if matches(block,id) else PackedByteArray()
static func cache(block,id):
	DirAccess.make_dir_recursive_absolute(DIR)
	var path=DIR+id
	var temp=path+"."+str(OS.get_process_id())+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if !f:return
	f.store_buffer(block)
	f.close()
	if DirAccess.rename_absolute(temp,path)!=OK:DirAccess.remove_absolute(temp)
static func prepare(g):
	if !available():
		model=await assemble(g,"CARBINE",[[BLOCKS[0],SIZE],[BLOCKS[1],SIZE]],HASH)
	if !rifle_ready():
		ak=await assemble(g,"AK-47",RIFLE_PARTS,RIFLE_HASH)
	g.sync_text=""
static func assemble(g,label,parts,hash):
	var data=PackedByteArray()
	var none=PackedByteArray()
	for i in parts.size():
		var id=parts[i][0]
		var size=parts[i][1]
		var block=cached(id,size)
		if block.is_empty():
			if "qa" in OS.get_cmdline_user_args():return none
			g.sync_text="SYNCING %s    %d / %d"%[label,i+1,parts.size()]
			g.display.queue_redraw()
			var req=HTTPRequest.new()
			g.add_child(req)
			req.use_threads=true
			req.accept_gzip=false
			req.max_redirects=0
			req.body_size_limit=size
			req.timeout=75.
			if req.request(ORIGIN+id+".part")!=OK:
				req.queue_free()
				return none
			var result=await req.request_completed
			req.queue_free()
			if result[0]!=HTTPRequest.RESULT_SUCCESS or result[1]!=200:return none
			block=result[3]
			if block.size()!=size or !matches(block,id):return none
			cache(block,id)
		data.append_array(block)
	return data if matches(data,hash) else none
