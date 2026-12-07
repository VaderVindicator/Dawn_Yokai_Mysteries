"""Reconstrói a componente musical dos geradores 080/081/085/088.
O residual PCM do mix aprovado é a faixa de efeitos. A soma inteira é exata.
Não modifica nenhum WAV anterior. Executar a partir de qualquer diretório.
"""
from pathlib import Path
import wave
import numpy as np
root=Path(__file__).resolve().parents[2]/'assets/audio/cinematics'
with wave.open(str(root/'wakeup_montage_089.wav'),'rb') as f:
    params=f.getparams(); sr=f.getframerate(); original=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype(np.int32)
assert sr==44100 and params.nchannels==1 and params.sampwidth==2 and len(original)==66*sr
parts=[]
t=np.arange(sr*5)/sr; y=np.zeros_like(t)
for start,freq in [(0.1,523.25),(.65,659.25),(1.2,783.99),(1.8,880),(2.4,783.99),(3.0,659.25),(3.6,587.33),(4.1,523.25)]:
    d=t-start; mask=d>=0; x=d[mask]; env=(1-np.exp(-x*35))*np.exp(-x*3.4)
    y[mask]+=.07*env*(np.sin(2*np.pi*freq*x)+.19*np.sin(2*np.pi*freq*2*x))
parts.append(y*np.minimum(1,t/.18)*np.minimum(1,(5-t)/.40))
for duration in [5,4,6,5]:
    t=np.arange(duration*sr)/sr; sig=np.zeros_like(t)
    melody=[523.25,659.25,783.99,698.46,587.33,659.25,523.25,783.99]
    for i,st in enumerate(np.arange(.05,duration,.48)):
        x=t-st; active=(x>=0)&(x<.44); z=x[active]
        sig[active]+=.075*np.sin(2*np.pi*melody[i%len(melody)]*z)*np.sin(np.pi*z/.44)**2
    parts.append(sig*np.minimum(1,t/.15)*np.minimum(1,(duration-t)/.22))
t=np.arange(13*sr)/sr; signal=np.zeros_like(t)
chords=[(261.63,329.63,392.0),(220.0,261.63,329.63),(174.61,220.0,261.63),(196.0,246.94,293.66)]
for i,start in enumerate(np.arange(.05,13,.52)):
    chord=chords[(i//6)%4]; note=chord[[0,1,2,1,2,0][i%6]]*2
    x=t-start; active=(x>=0)&(x<.85); z=x[active]
    signal[active]+=.069*(np.sin(2*np.pi*note*z)+.17*np.sin(4*np.pi*note*z))*np.minimum(z/.035,1)*np.exp(-3*z)*np.minimum((.85-z)/.12,1)
for i,start in enumerate(np.arange(0,13,3.12)):
    x=t-start; active=(x>=0)&(x<3.12); z=x[active]
    for note in chords[i%4]:
        signal[active]+=.018*np.sin(2*np.pi*note*z)*np.minimum(z/.35,1)*np.minimum((3.12-z)/.4,1)
parts.append(signal*np.minimum(t/.2,1)*np.minimum((13-t)/.45,1))
t=np.arange(12*sr)/sr
def ramp(a,b):
    q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
sig=(.045*np.sin(2*np.pi*261.63*t)+.024*np.sin(2*np.pi*329.63*t)+.025*np.sin(2*np.pi*392*t))*(1-ramp(1.3,3.3))
sig+=ramp(2.0,5.5)*(.065*np.sin(2*np.pi*55*t)+.046*np.sin(2*np.pi*58.27*t)+.021*np.sin(2*np.pi*110*t))
parts.append(sig*ramp(0,.18)*(1-ramp(11.5,12.0)))
parts.append(np.zeros(16*sr)) # quarto: respiração, ambiente, pássaros, alarme e botão são efeitos
music=np.trunc(np.concatenate(parts)*32767).astype(np.int32)
# Plano romântico exclusivamente musical: eliminar resíduos de arredondamento.
music[25*sr:38*sr]=original[25*sr:38*sr]
sfx=original-music
assert np.array_equal(music+sfx,original)
for name,data in [('opening_music_097',music),('opening_sfx_097',sfx)]:
    assert np.max(np.abs(data))<=32767
    with wave.open(str(root/(name+'.wav')),'wb') as f:
        f.setparams(params);f.writeframes(data.astype('<i2').tobytes())
# Prévia curta com rampas, derivada do material real.
for name,data,start in [('preview_music_097',music,25),('preview_sfx_097',sfx,60)]:
    clip=data[start*sr:(start+2)*sr].copy(); env=np.minimum(1,np.arange(len(clip))/(sr*.06))*np.minimum(1,np.arange(len(clip)-1,-1,-1)/(sr*.12))
    with wave.open(str(root/(name+'.wav')),'wb') as f:
        f.setparams(params);f.writeframes((clip*env).astype('<i2').tobytes())
print(f'{len(original)} amostras: soma PCM exata; picos: música {np.max(abs(music))}, efeitos {np.max(abs(sfx))}, original {np.max(abs(original))}')
