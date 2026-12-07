"""Offline audit; mathematical reference poses, not engine execution."""
from pathlib import Path
import json, re, sys, zipfile, wave, subprocess, math
import numpy as np
root=Path(__file__).resolve().parents[2]
preview=(root/'scripts/cinematics/summer_preview.gd').read_text()
wake=(root/'scripts/cinematics/wakeup_montage.gd').read_text()
starts=[float(x) for x in re.search(r'const SHOT_STARTS := \[([^]]+)\]',preview)[1].split(',')]
assert starts==[0,5,10,14,20,25,31,38,43,50,56,60] and 'const DURATION := 66.0' in preview
lengths=np.diff(starts+[66]);assert list(lengths)==[5,5,4,6,5,6,7,5,7,6,4,6]
for frame in range(3961):
    t=frame/60;shot=max(i for i,s in enumerate(starts) if s<=t)
    assert 0<=t-starts[shot]<=lengths[shot]+1e-9
assert 'nightmare.visible = shot >= 7 and shot < 9' in preview and 'wakeup.visible = shot >= 9' in preview
assert not re.search(r'GameState\.\w+',preview+wake)
assert 'sleeper.reset_pose()' in wake and 'alarm_button.position = alarm_top_rest' in wake
for f in root.rglob('*.json'):json.loads(f.read_text())
# Check source scene paths of the copied furniture and eyelids.
geom=(root/'assets/environments/bedroom/bedroom_geometry.tscn').read_text()
for name,parent in [('OutsideView','Window'),('AlarmTop','Nightstand'),('AlarmDigitA','Nightstand'),('AlarmDigitB','Nightstand')]:
    assert re.search(r'\[node name="'+name+r'"[^\n]*parent="'+parent+r'"\]',geom)
model=(root/'scenes/characters/dawn_final_model.tscn').read_text()
for side in ['Left','Right']:
    for suffix in ['EyeGroup','ClosedEye']:assert f'name="{side}{suffix}"' in model

def sm(a,b,t):
    u=min(1,max(0,(t-a)/(b-a)));return u*u*(3-2*u)
def rx(a):
    c,s=math.cos(a),math.sin(a);return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def rz(a):
    c,s=math.cos(a),math.sin(a);return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def ry(a):
    c,s=math.cos(a),math.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
S=np.array([.13,1.02,-2.07]);Q=np.array([.13,.92,-2.07]);A=np.array([-.25,.90,-2.90]);button=np.array([-.97,.914,-3.19]); shoulder=np.array([-.242,.37,0]);upper=np.array([-.025,-.175,0]);lower=np.array([0,-.185,.008]);maxreach=np.linalg.norm(upper)+np.linalg.norm(lower)
def state(shot,t):
    day=sm(.4,3.8,t) if shot==11 else float(shot==12)
    rise=turn=weight=press=0.
    if shot==10:
        rise=sm(.30,1.22,t)*(1-sm(4.35,5.85,t))
    elif shot==12:
        rise=sm(.82,1.64,t)*(1-sm(4.5,5.45,t));turn=sm(1.64,2.45,t)*(1-sm(3.95,4.5,t));weight=sm(2.42,3.10,t)*(1-sm(3.40,3.95,t));press=sm(3.10,3.25,t)*(1-sm(3.30,3.48,t))
    pelvis=(S+(Q-S)*rise)*(1-turn)+A*turn
    rot=ry(-.38*turn)@rx(-math.pi/2*(1-rise));rootpos=pelvis-rot@np.array([0,.54,0])
    armorigin=pelvis+rot@rz(.86*weight)@shoulder
    target=button+np.array([0,.058-.024*press,0])
    return np.r_[day,rise,turn,weight,press,pelvis,rootpos,np.linalg.norm(target-armorigin)]
for shot,seconds in [(10,6),(11,4),(12,6)]:
    samples=[state(shot,i/60) for i in range(seconds*60+1)]
    for i,v in enumerate(samples):
        assert np.isfinite(v).all() and np.all((v[:5]>=0)&(v[:5]<=1))
        assert np.array_equal(v,state(shot,(seconds*60-(seconds*60-i))/60))
    assert np.allclose(samples[0][5:8],S) and np.allclose(samples[-1][5:8],S)
# Hand centre at full reach, including all samples with the button depressed at full arm weight.
reach_values=[state(12,i/600)[-1] for i in range(1860,2041)]
assert max(reach_values)<=maxreach, (max(reach_values),maxreach)
assert state(11,0)[0]==0 and state(11,4)[0]==1
assert state(12,3.25)[4]==1 and state(12,6)[4]==0
print(f'3961 instantes da linha do tempo; 963 estados analíticos dos três planos; 181 amostras do alcance máximo do braço: {max(reach_values):.4f} <= {maxreach:.4f} m. Sem teste de clipping ou contato real.')
with wave.open(str(root/'assets/audio/cinematics/nightmare_montage_088.wav'),'rb') as a,wave.open(str(root/'assets/audio/cinematics/wakeup_montage_089.wav'),'rb') as b:
    assert a.getframerate()==b.getframerate()==44100 and a.getnframes()==50*44100 and b.getnframes()==66*44100
    assert a.getnchannels()==b.getnchannels()==1 and a.getsampwidth()==b.getsampwidth()==2
    assert a.readframes(a.getnframes())==b.readframes(50*44100)
    data=np.frombuffer(b.readframes(16*44100),dtype='<i2').astype(int);assert 0<np.max(abs(data))<32767 and data[0]==0 and abs(data[-1])<=1
print('WAV 66 s: PCM inicial de 50 s idêntico; novos 16 s sem saturação digital.')
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={'project.godot','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
assert changed<=version|{'README.md','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd'},changed
for n in version-{'scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}:assert now[n]==old[n].replace(b'0.8.8',b'0.8.9'),n
prior=old['scripts/cinematics/summer_preview.gd'].decode()
for func in ['_apply_walk','_sync_audio','_toggle_play','_restart','_seek','_drag_started','_drag_ended','_change_rate','_toggle_mute','_step_frame','_request_skip','_cancel_skip','_return_menu','_build_interface','_button','_input']:
    def chunk(s):return s.split('func '+func+'(')[1].split('\nfunc ')[0].strip()
    assert chunk(prior)==chunk(preview),func
for n in old:
    if n.startswith(('assets/','data/','scenes/characters/')) or n in ['scripts/cinematics/summer_montage.gd','scripts/cinematics/romantic_montage.gd','scripts/cinematics/nightmare_montage.gd','scenes/cinematics/summer_preview.tscn','scripts/dialogue/wakeup_sequence.gd']:
        assert now[n]==old[n],n
refs=set()
for p in root.rglob('*'):
    if p.suffix in {'.gd','.tscn','.godot','.gdshader'}:
        for r in re.findall(r'res://[^"\n]+',p.read_text()):
            if (root/r[6:]).is_file():refs.add(r)
            elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r):raise AssertionError((p,r))
print(f'{len(refs)} referências existentes; {len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; {len(now)-len(old)} novos (antes do relatório); 0 excluídos.')
for check in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
    print('PASS '+check,flush=True)
print('6/6 regressões offline. Não testa compilação, skinning, contato, oclusão, som percebido ou FPS na Godot.')
