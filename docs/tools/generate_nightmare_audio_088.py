"""Original synthesized suspense; preserve the first 38 seconds byte for byte."""
from pathlib import Path
import wave
import numpy as np
root=Path(__file__).resolve().parents[2]/'assets/audio/cinematics'
with wave.open(str(root/'romantic_montage_085.wav'),'rb') as f:
    sr=f.getframerate(); params=f.getparams(); first=f.readframes(f.getnframes())
assert params.nchannels==1 and params.sampwidth==2 and sr==44100
n=12*sr;t=np.arange(n)/sr
rng=np.random.default_rng(886)
def ramp(a,b):
    q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
# A final fragment of original gentle harmony, then dissonant sustained tones.
sig=(.045*np.sin(2*np.pi*261.63*t)+.024*np.sin(2*np.pi*329.63*t)+.025*np.sin(2*np.pi*392*t))*(1-ramp(1.3,3.3))
sig+=ramp(2.0,5.5)*(.065*np.sin(2*np.pi*55*t)+.046*np.sin(2*np.pi*58.27*t)+.021*np.sin(2*np.pi*110*t))
# Heartbeat doublets, slowly growing but without sharp transients.
for i,start in enumerate([2.55,3.65,4.65,5.55,6.35,7.12,7.86,8.58,9.28,10.0,10.72,11.44]):
    for offset,volume in [(0,.10),(.17,.065)]:
        x=t-start-offset;mask=(x>=0)&(x<.24);z=x[mask]
        sig[mask]+=volume*np.minimum(z/.018,1)*np.exp(-z*22)*np.sin(2*np.pi*(62*z-45*z*z))
noise=rng.normal(0,1,n)
# Smooth, quiet wind with low-pass filtering; no abrupt peak or jump scare.
k=np.exp(-np.arange(220)/35);k/=k.sum();wind=np.convolve(noise,k,mode='same')
sig+=wind*.16*ramp(3.5,7.0)*(0.75+0.25*np.sin(2*np.pi*.28*t))
sig+=.042*ramp(6.5,9.8)*np.sin(2*np.pi*(145*t+2.2*t*t))
sig*=ramp(0,.18)*(1-ramp(11.5,12.0))
with wave.open(str(root/'nightmare_montage_088.wav'),'wb') as f:
    f.setparams(params); f.writeframes(first+np.int16(np.clip(sig,-.85,.85)*32767).tobytes())
