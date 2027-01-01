"""Generate one signed cumulative desktop update. Run from a development checkout."""
import gzip, argparse, base64, hashlib, json, os, subprocess, tempfile
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('serial', type=int)
p.add_argument('version')
p.add_argument('--project',type=Path,required=True)
p.add_argument('--base',type=Path,required=True)
p.add_argument('--key',type=Path,required=True)
a=p.parse_args()
out=Path(__file__).resolve().parent
assert not a.key.resolve().is_relative_to(out)
assert 0<a.serial<1000000000 and len(a.version.split('.'))==3 and all(str(int(q))==q and int(q)>=0 for q in a.version.split('.'))
assert (out/'release.pub').read_bytes()==subprocess.check_output(['openssl','pkey','-in',a.key,'-pubout'])
feed=out/'updates'/'desktop72'
feed.mkdir(parents=True,exist_ok=True)
target=feed/'latest.json'
if target.is_file():
    prev=json.loads(target.read_text())
    assert int(prev['serial'])<a.serial and tuple(map(int,prev['version'].split('.')))<tuple(map(int,a.version.split('.')))
assert (out/'base.sha256').read_text().split()[0]==hashlib.sha256(a.base.read_bytes()).hexdigest()
with tempfile.TemporaryDirectory() as work:
    package=Path(work)/'build.pck'
    assets=a.project.resolve()/'production'
    for name in ('pxl.glb','oscar.glb','mark_23__animated_free.glb'):
        raw=(assets/name).read_bytes()
        assert hashlib.sha256(raw).hexdigest() in (assets/'Credits.txt').read_text()
        (assets/(name+'.gz')).write_bytes(gzip.compress(raw,compresslevel=6,mtime=0))
    # Export an unmodified pistol as a gzip stream, just like the two rigs.
    # Preserve the preset and raw GLB for independent standalone builds.
    preset=a.project.resolve()/'export_presets.cfg'
    saved=preset.read_bytes()
    try:
        assert b'exclude_filter="production/ak47.glb,' in saved
        preset.write_bytes(saved.replace(b'exclude_filter="production/ak47.glb,',b'exclude_filter="production/mark_23__animated_free.glb,production/ak47.glb,',1))
        subprocess.run(['godot','--headless','--path',a.project.resolve(),'--export-patch','Windows Desktop',str(package),'--patches',str(a.base.resolve())],check=True)
    finally:
        preset.write_bytes(saved)
        (assets/'mark_23__animated_free.glb.gz').unlink(missing_ok=True)
    data=package.read_bytes()
assert data.startswith(b'GDPC') and 32<len(data)<100*1024*1024
sha=hashlib.sha256(data).hexdigest()
manifest={'family':'lasttram-win64-720','serial':str(a.serial),'version':a.version,'bytes':str(len(data)),'sha256':sha}
msg=('\n'.join(manifest.values())+'\n').encode()
sig=subprocess.check_output(['openssl','dgst','-sha256','-sign',a.key],input=msg)
manifest['signature']=base64.b64encode(sig).decode()
(feed/(sha+'.pck')).write_bytes(data)
target.write_text(json.dumps(manifest,indent=2)+'\n')
print('Prepared',a.version,len(data),sha)
