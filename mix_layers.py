"""Rebuild short one-shots from the existing Last Tram recordings, 24 kHz mono PCM."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile
import sys
root=Path(sys.argv[1])/'fx'
sr=24000
def read(n):
 r,x=wavfile.read(root/(n+'.wav'))
 return signal.resample_poly(x.astype(float)/32768,sr,r)
def band(x,lo,hi):
 return signal.sosfilt(signal.butter(3,[lo,hi],btype='band',fs=sr,output='sos'),x)
def save(n,x,secs,fall):
 y=x[:round(secs*sr)].copy()
 t=np.arange(len(y))/sr
 y*=np.exp(-fall*t)*np.clip((secs-t)/.043,0,1)**2*np.clip(t/.001,0,1)
 wavfile.write(root/('vm_'+n+'.wav'),sr,(y*(30000/np.max(np.abs(y)))).astype('<i2'))
shot=read("shot")
save("crack",band(shot,240,10000),.34,8)
save("thump",band(shot,50,195),.31,9)
save("bolt",band(read("action"),510,9400),.15,3)
tail=band(shot,310,3800)
save("street",sum(np.roll(tail,round(sr*t))*v for t,v in [(.082,1.),(.136,.6),(.233,.41)]),.495,4)
save("fracture",band(read('crumple')+0.,530,8200),.18,7)
