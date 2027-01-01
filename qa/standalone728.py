"""Export a separate, fully embedded 7.2.8 build using the original 7.2 update family."""
from pathlib import Path
import tempfile,sys,shutil,hashlib,subprocess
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
 change(p/'project.godot','config/version="7.2.0"','config/version="7.2.8"')
 d=p/'delivery.gd'
 change(d,'const BASE="7.2.0"','const BASE="7.2.8"')
 change(d,'var serial=0','var serial=8')
 change(d,'var high_water=0','var high_water=8')
 change(d,'for id in versions:', 'for id in versions:\n\t\tif id<=8:continue')
 change(d,'if serial>0:', 'if serial>8:')
 subprocess.run(['godot','--headless','--path',str(p),'--export-release','Windows Desktop',str(out)],check=True)
 assert out.stat().st_size>610000000
 print(out,out.stat().st_size,hashlib.sha256(out.read_bytes()).hexdigest())
