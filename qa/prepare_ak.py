"""Lossless selection of the supplied rifle. No geometry or image decoding."""
from pathlib import Path
import struct,json,hashlib,sys
sha=lambda b:hashlib.sha256(b).hexdigest()
raw=Path(sys.argv[1]).read_bytes()
off=28+struct.unpack_from('<I',raw,12)[0]
b=json.loads(raw[20:off-8])
assert sha(raw)=='18d33fed671b243cfcd6d0c43c4193c81c94d84135708eab71d85fb2d9e1edc3'
b['nodes'][3]['children']=[6]
b['nodes']=b['nodes'][:19]
for key,count in dict(meshes=4,materials=2,textures=6,images=6,skins=1,bufferViews=15).items():
 b[key]=b[key][:count]
for anim in b['animations']:
 anim['channels']=[x for x in anim['channels'] if 6<=x['target']['node']<=18]
b['animations']=[a for a in b['animations'] if a['channels']]
v=b['bufferViews'][-1]
n=(v['byteOffset']+v['byteLength']+3)//4*4
b['buffers'][0]['byteLength']=n
j=json.dumps(b,separators=(',',':')).encode()
j+=b' '*(-len(j)%4)
data=struct.pack('<4sIII4s',b'glTF',2,28+len(j)+n,len(j),b'JSON')+j+struct.pack('<I4s',n,b'BIN\0')+raw[off:off+n]
assert data[28+len(j):]==raw[off:off+n]
Path(sys.argv[2]).write_bytes(data)
target=Path(sys.argv[3])
target.mkdir(exist_ok=True,parents=True)
ids=[]
for i in range(0,len(data),11940000):
 block=data[i:i+11940000]
 (target/(sha(block)+'.part')).write_bytes(block)
 ids.append([sha(block),len(block)])
print(json.dumps(dict(source=sha(raw),sha=sha(data),size=len(data),blocks=ids)))
