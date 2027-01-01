"""Export a separate, fully embedded 7.2.8 build using the original 7.2 update family."""
from pathlib import Path
import tempfile,sys,shutil,hashlib,subprocess,json,struct,gzip
src=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
assert out.suffix=='.exe' and src not in out.parents
def change(path,old,new):
 s=path.read_text()
 assert old in s,old
 path.write_text(s.replace(old,new))
with tempfile.TemporaryDirectory(dir=src.parent) as temp:
 p=Path(temp)/'game'
 shutil.copytree(src,p,ignore=shutil.ignore_patterns('.git'))
 imp=p/'production'
 parts=Path(__file__).resolve().parents[1]/'updates'/'desktop72'/'assets'
 weapon=imp/'fps_animated_carbine.glb'
 data=b''.join((parts/(h+'.part')).read_bytes() for h in ('e7f38bce00681aefe4aea7b2ace9c98dda111298cc0e1ea2225357178116a52a','ab0145fed2a8dd52d83c7003a50fec22c2b9a35188355a9bae114c1e5d968b4a'))
 assert hashlib.sha256(data).hexdigest()=='c2c946ad48f65bedb8a6c2a055b658788c492d6dd238ccdae990ef83a4b7e61c'
 assert hashlib.sha256((imp/'ak47.glb').read_bytes()).hexdigest()=='cf8406ff5b26b734fad164c671240e01ed96600d5bcd29618705ffef0604d642'
 weapon.write_bytes(data)
 change(p/'export_presets.cfg','production/ak47.glb,production/fps_animated_carbine.glb,','')
 # Retain ALL motion accessors and the actual casing material. Only unused
 # legacy textures are excluded from this offline copy. Work in a temp tree.
 old=imp/'akm_fps_animation.glb'
 raw=old.read_bytes()
 start=28+struct.unpack_from('<I',raw,12)[0]
 meta=json.loads(raw[20:start-8])
 assert len(meta['images'])==34 and meta['materials'][1]['name']=='bullet_casing.001'
 assert all(i['bufferView']==9+j for j,i in enumerate(meta['images']))
 data=bytearray(raw[start:start+meta['bufferViews'][9]['byteOffset']])
 for i in [2,3,4]:
  v=meta['bufferViews'][i+9]
  payload=raw[start+v['byteOffset']:start+v['byteOffset']+v['byteLength']]
  v['byteOffset']=len(data)
  data+=payload+b'\0'*(-len(payload)%4)
  meta['images'][i]['bufferView']=7+i
  meta['textures'][i]['source']=i-2
 meta['images']=meta['images'][2:5]
 meta['textures']=meta['textures'][2:5]
 meta['bufferViews']=meta['bufferViews'][:9]+meta['bufferViews'][11:14]
 assert all(a.get('bufferView',0)<9 for a in meta['accessors'])
 for i,m in enumerate(meta['materials']):
  if i!=1:
   meta['materials'][i]={'name':m['name']}
   continue
  m['normalTexture']['index']=2
  m['pbrMetallicRoughness']['baseColorTexture']['index']=0
  m['pbrMetallicRoughness']['metallicRoughnessTexture']['index']=1
 meta['buffers'][0]['byteLength']=len(data)
 j=json.dumps(meta,separators=(',',':')).encode()
 j+=b' '*(-len(j)%4)
 driver=struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(data),len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data
 assert len(driver)<8388608
 (imp/'akm_fps_animation.glb.gz').write_bytes(gzip.compress(driver,mtime=0))
 change(p/'export_presets.cfg','exclude_filter="production/pxl.glb,','exclude_filter="production/akm_fps_animation.glb,pbr/fabric_leather_01_height.jpg,pbr/metal_plate_02_height.jpg,pbr/Infinite-Level_02_Tangent_SmoothUV.jpg,pbr/Map-COL.jpg,pbr/Map-SPEC.jpg,models/Mouth.glb,models/Operator.glb,production/pxl.glb,')
 change(p/'project.godot','config/version="7.2.0"','config/version="7.2.8"')
 d=p/'delivery.gd'
 change(d,'const BASE="7.2.0"','const BASE="7.2.8"')
 change(d,'var serial=0','var serial=8')
 change(d,'var high_water=0','var high_water=8')
 change(d,'for id in versions:', 'for id in versions:\n\t\tif id<=8:continue')
 change(d,'if serial>0:', 'if serial>8:')
 subprocess.run(['godot','--headless','--path',str(p),'--export-release','Windows Desktop',str(out)],check=True)
 assert 500000000<out.stat().st_size<536870912
 print(out,out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
