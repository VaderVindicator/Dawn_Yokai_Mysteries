"""Tema romântico original; preserva exatamente o PCM dos primeiros 25 s."""
from pathlib import Path
import wave
import numpy as np
root=Path(__file__).resolve().parents[2]/'assets/audio/cinematics'
with wave.open(str(root/'summer_montage_081.wav'),'rb') as f:
    sr=f.getframerate(); params=f.getparams(); first=f.readframes(f.getnframes())
t=np.arange(13*sr)/sr
signal=np.zeros_like(t)
# Gentle original arpeggio and sustained harmony.
chords=[(261.63,329.63,392.0),(220.0,261.63,329.63),(174.61,220.0,261.63),(196.0,246.94,293.66)]
for i,start in enumerate(np.arange(0.05,13,.52)):
    chord=chords[(i//6)%4]; note=chord[[0,1,2,1,2,0][i%6]]*2
    x=t-start; active=(x>=0)&(x<.85); z=x[active]
    signal[active]+=.069*(np.sin(2*np.pi*note*z)+.17*np.sin(4*np.pi*note*z))*np.minimum(z/.035,1)*np.exp(-3*z)*np.minimum((.85-z)/.12,1)
for i,start in enumerate(np.arange(0,13,3.12)):
    x=t-start; active=(x>=0)&(x<3.12); z=x[active]
    for note in chords[i%4]:
        signal[active]+=.018*np.sin(2*np.pi*note*z)*np.minimum(z/.35,1)*np.minimum((3.12-z)/.4,1)
env=np.minimum(t/.2,1)*np.minimum((13-t)/.45,1)
with wave.open(str(root/'romantic_montage_085.wav'),'wb') as f:
    f.setparams(params); f.writeframes(first+np.int16(np.clip(signal*env,-.9,.9)*32767).tobytes())
