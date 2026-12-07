"""Auditoria offline: timeline, estados analíticos, PCM, referências, regressões e diff."""
from pathlib import Path
import math, re, sys, zipfile, wave, subprocess
import numpy as np
root=Path(__file__).resolve().parents[2]
preview=(root/'scripts/cinematics/summer_preview.gd').read_text()
nightmare=(root/'scripts/cinematics/nightmare_montage.gd').read_text()
starts=[float(x) for x in re.search(r'const SHOT_STARTS := \[([^]]+)\]',preview)[1].split(',')]
assert starts==[0,5,10,14,20,25,31,38,43] and 'const DURATION := 50.0' in preview
lengths=np.diff(starts+[50]);assert list(lengths)==[5,5,4,6,5,6,7,5,7]
for frame in range(3001):
    t=frame/60;shot=max(i for i,s in enumerate(starts) if s<=t)
    assert -1e-9<=t-starts[shot]<=lengths[shot]+1e-9
    if shot>=7: assert 0<=t-38<=12
assert 'transformation.sample_transform(t, true)' in nightmare
assert 'nightmare.visible = shot >= 7' in preview
assert 'romance.select_shot(-1)' in preview
assert not re.search(r'GameState\.\w+',preview+nightmare)
def sm(a,b,t):
    u=min(1,max(0,(t-a)/(b-a)));return u*u*(3-2*u)
def state(t):
    a=sm(0,1.18,t);r=sm(2.55,4.85,t);ret=sm(4.85,7,t)
    x=-1.05+.34*a-.72*r-.08*ret;z=.055+.13*r+.79*ret
    return (x,z,sm(2,3.5,t),sm(3,8,t),sm(7,10,t),sm(2.55,4.65,t))
values=[state(i/60) for i in range(721)]
assert values[0][2:]==(0,0,0,0) and values[-1][2:]==(1,1,1,1)
for i,v in enumerate(values):
    assert all(math.isfinite(x) for x in v)
    assert -1.52<=v[0]<=-.70 and .05<=v[1]<=1
    assert all(0<=x<=1 for x in v[2:])
    assert v==state((720-(720-i))/60)
    if i: assert all(v[k]>=values[i-1][k]-1e-10 for k in range(2,6))
# Camera checks: conservative boxes around actors on wide shots (no exact mesh/occlusion tests).
def project(point,target,offset,size):
    point,target,offset=map(np.array,(point,target,offset));f=-offset/np.linalg.norm(offset);r=np.cross(f,[0.,1.,0.]);r/=np.linalg.norm(r);up=np.cross(r,f);p=point-target
    return abs(p@r)<=size*16/9/2 and abs(p@up)<=size/2
for t in np.linspace(5,11.55,394):
    x,z,_,_,c,_=state(t);v=sm(5,11.5,t);target=[-.50,1.04+.21*v,.30];offset=[.75+.70*v,.65+.40*v,5+v];size=3.65+v
    for cx,cz,h,w in [(x,z,1.72,.45),(0,0,max(1.92,2.98*(.63+.37*c)),.85)]:
        for xx in (cx-w,cx+w):
            for yy in (0,h):
                for zz in (cz-.45,cz+.45):
                    assert project([xx,yy,zz],target,offset,size),(t,cx,xx,yy,zz)
with wave.open(str(root/'assets/audio/cinematics/romantic_montage_085.wav'),'rb') as a,wave.open(str(root/'assets/audio/cinematics/nightmare_montage_088.wav'),'rb') as b:
    assert a.getframerate()==b.getframerate()==44100 and b.getnframes()==50*44100
    assert a.getnchannels()==b.getnchannels()==1 and a.getsampwidth()==b.getsampwidth()==2
    assert a.readframes(a.getnframes())==b.readframes(38*44100)
    data=np.frombuffer(b.readframes(12*44100),dtype='<i2').astype(int);assert 0<np.max(abs(data))<32767 and data[0]==0 and abs(data[-1])<=1
print('3001 instantes da linha do tempo; 721 estados analíticos da transformação/recuo; 394 amostras conservadoras de enquadramento amplo; WAV 50 s com PCM dos 38 s iniciais idêntico.')
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={'project.godot','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
assert changed<=version|{'README.md','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd'},changed
for n in version-{'scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}:assert now[n]==old[n].replace(b'0.8.7',b'0.8.8'),n
prior=old['scripts/cinematics/summer_preview.gd'].decode()
for func in ['_apply_walk','_sync_audio','_toggle_play','_restart','_seek','_drag_started','_drag_ended','_change_rate','_toggle_mute','_step_frame','_request_skip','_cancel_skip','_return_menu','_build_interface','_button','_input']:
    def chunk(s):return s.split('func '+func+'(')[1].split('\nfunc ')[0].strip()
    assert chunk(prior)==chunk(preview),func
for n in old:
    if n.startswith(('assets/','data/','scenes/characters/')) or n in ['scripts/player/creature_model.gd','scripts/player/creature_transformation.gd','scripts/player/jun_model.gd','scripts/player/jun_face_rig.gd','scripts/cinematics/summer_montage.gd','scripts/cinematics/romantic_montage.gd','scenes/cinematics/summer_preview.tscn']:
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
print('6/6 regressões offline. Não testa compilação, oclusão, contato visual, renderização, som percebido nem FPS na Godot.')
