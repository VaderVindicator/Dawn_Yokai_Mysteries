"""Som original sintetizado; preserva as amostras exatas do passeio aprovado."""
from pathlib import Path
import wave
import numpy as np
ROOT=Path(__file__).resolve().parents[2]/'assets/audio/cinematics'
with wave.open(str(ROOT/'summer_01.wav'),'rb') as f:
    sr=f.getframerate(); params=f.getparams(); first=f.readframes(f.getnframes())
rng=np.random.default_rng(81)
parts=[first]
for duration, kind in [(5,'pc'),(4,'phone'),(6,'pool'),(5,'podium')]:
    t=np.arange(duration*sr)/sr
    env=np.minimum(1,t/.15)*np.minimum(1,(duration-t)/.22)
    sig=np.zeros(t.shape)
    melody=[523.25,659.25,783.99,698.46,587.33,659.25,523.25,783.99]
    for i,st in enumerate(np.arange(.05,duration,.48)):
        x=t-st; active=(x>=0)&(x<.44); z=x[active]
        sig[active]+=.075*np.sin(2*np.pi*melody[i%len(melody)]*z)*np.sin(np.pi*z/.44)**2
    if kind in ('pc','phone'):
        for st in np.arange(.25,duration,.31 if kind=='pc' else .52):
            x=t-st; active=(x>=0)&(x<.08); z=x[active]
            sig[active]+=.04*np.exp(-45*z)*(rng.normal(0,.6,z.size) if kind=='pc' else np.sin(2*np.pi*880*z))
    else:
        noise=rng.normal(0,1,len(t)); smooth=np.convolve(noise,np.ones(14)/14,mode='same')
        pulse=(.5+.5*np.sin(2*np.pi*t*(1.6 if kind=='pool' else 6.7)))**2
        sig+=smooth*pulse*(.15 if kind=='pool' else .23)
    parts.append(np.int16(np.clip(sig*env,-.9,.9)*32767).tobytes())
with wave.open(str(ROOT/'summer_montage_081.wav'),'wb') as f:
    f.setparams(params); f.writeframes(b''.join(parts))
