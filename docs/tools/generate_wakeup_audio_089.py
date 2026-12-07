"""Original synthesized bedroom ambience; preserve previous 50 seconds exactly."""
from pathlib import Path
import wave
import numpy as np
root=Path(__file__).resolve().parents[2]/'assets/audio/cinematics'
with wave.open(str(root/'nightmare_montage_088.wav'),'rb') as f:
    sr=f.getframerate(); params=f.getparams(); first=f.readframes(f.getnframes())
assert params.nchannels==1 and params.sampwidth==2 and sr==44100 and params.nframes==50*sr
n=16*sr;t=np.arange(n)/sr
rng=np.random.default_rng(889)
def ramp(a,b):
    q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
noise=rng.normal(0,1,n);k=np.exp(-np.arange(160)/24);k/=k.sum();air=np.convolve(noise,k,mode='same')
sig=.025*air + .012*np.sin(2*np.pi*98*t)*(1-ramp(4,6))
# Respiração breve após o susto, gradualmente calma.
for st in [.42,1.02,1.65,2.38,3.25,4.35]:
    x=t-st;mask=(x>=0)&(x<.49);z=x[mask];sig[mask]+=.19*air[mask]*np.sin(np.pi*z/.49)**2
# Pássaros na passagem para a manhã.
for st in [8.0,8.75,9.55,13.9,14.7]:
    x=t-st;mask=(x>=0)&(x<.23);z=x[mask];sig[mask]+=.021*np.sin(2*np.pi*(1550*z+1600*z*z))*np.sin(np.pi*z/.23)**2
# Alarme em pares suaves desde 60 s até o botão ser pressionado (63,25 s).
for st in [10.0,10.21,10.82,11.03,11.64,11.85,12.46,12.67,13.07]:
    x=t-st;mask=(x>=0)&(x<.18)&(t<13.25);z=x[mask];sig[mask]+=.105*np.sin(2*np.pi*880*z)*np.sin(np.pi*z/.18)**2
x=t-13.25;mask=(x>=0)&(x<.08);z=x[mask];sig[mask]+=.06*air[mask]*np.sin(np.pi*z/.08)**2
sig*=ramp(0,.15)*(1-ramp(15.55,16))
with wave.open(str(root/'wakeup_montage_089.wav'),'wb') as f:
    f.setparams(params);f.writeframes(first+np.int16(np.clip(sig,-.85,.85)*32767).tobytes())
