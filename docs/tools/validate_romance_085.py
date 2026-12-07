"""Offline audit: not a Godot compiler, render or physics test.
Usage: python docs/tools/validate_romance_085.py path-to-approved-0.8.4.zip
"""
from pathlib import Path
import math, re, sys, wave, zipfile, subprocess
import numpy as np
root=Path(__file__).resolve().parents[2]
preview=(root/'scripts/cinematics/summer_preview.gd').read_text()
romance=(root/'scripts/cinematics/romantic_montage.gd').read_text()
starts=[float(x) for x in re.search(r'const SHOT_STARTS := \[([^]]+)\]',preview)[1].split(',')]
assert starts==[0,5,10,14,20,25,31] and 'const DURATION := 38.0' in preview
lengths=np.diff(starts+[38]);assert list(lengths)==[5,5,4,6,5,6,7]
for frame in range(2281):
    t=frame/60;shot=max(i for i,start in enumerate(starts) if start<=t)
    assert -1e-9<=t-starts[shot]<=lengths[shot]+1e-9
    assert (shot<5) or shot-5 in (0,1)
assert 'var ceremony := t < 3.5' in romance
assert not re.search(r'GameState\.\w+',preview+romance)
# Conservative projection of actor envelopes in proposed camera setup; not mesh occlusion tests.
def camera_box(point,target,size,low,high):
    point,target=np.array(point),np.array(target);f=target-point;f/=np.linalg.norm(f)
    r=np.cross(f,[0.,1.,0.]);r/=np.linalg.norm(r);up=np.cross(r,f)
    for x in (low[0],high[0]):
      for y in (low[1],high[1]):
       for z in (low[2],high[2]):
        p=np.array([x,y,z])-target
        assert abs(p@r)<size*16/9/2 and abs(p@up)<size/2,(point,target,size,p)
def smooth(a,b,x):
    q=min(1,max(0,(x-a)/(b-a)));return q*q*(3-2*q)
prev=0
for t in np.linspace(0,6,361):
    walk=min(t,2.4);brake=min(1,max(0,(walk-1.9)/.5));d=.66*(min(walk,1.9)+.5*(brake-.5*brake*brake));settled=smooth(1.9,2.4,t)
    assert prev-1e-9<=d<=1.419+1e-9;prev=d
    z=-1.6+d;target=np.array([0,1.04,z]);camera_box(target+[1.7-.9*settled,1.05-.5*settled,4.6],target,3.4+(2.75-3.4)*smooth(0,6,t),[-.87,0,z-.46],[.87,1.95,z+.46])
# Two-link reach check at the full contact pose, including conservative height perturbations.
# Uses the original arm rest offsets from the two rigs, not a physics/render test.
def rot_y(a):return np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
max_residual=0.; max_extension=0.
for y_offset in np.linspace(-.012,.012,101):
    for side,root_pos,angle,shoulder,upper,lower,target in [
      ('Dawn',[-.43,0,0],.13,[.242,.91,0],[.025,-.175,0],[0,-.185,.008],[-.043,.755,.12]),
      ('Jun',[.43,0,0],-.13,[-.20,1.13,0],[-.086,-.19,0],[-.039,-.267,.015],[.043,.755,.12])]:
        origin=np.array(root_pos)+rot_y(angle)@shoulder+np.array([0,y_offset,0]);v=np.array(target)-origin
        d=np.linalg.norm(v);a,b=np.linalg.norm(upper),np.linalg.norm(lower)
        assert abs(a-b)<d<a+b-.0001,(side,d,a+b)
        direct=v/d;along=(a*a-b*b+d*d)/(2*d);pole=np.array([0.,0.,1.]);pole-=direct*(direct@pole);pole/=np.linalg.norm(pole)
        elbow=direct*along+pole*math.sqrt(max(0,a*a-along*along));end=v-elbow
        max_residual=max(max_residual,abs(np.linalg.norm(elbow)-a),abs(np.linalg.norm(end)-b));max_extension=max(max_extension,d/(a+b))
assert max_residual<1e-8
for t in np.linspace(0,7,421):
    if t<3.5:camera_box([1.65-.32*t,1.85,4.9],[0,1.15,-.1],3.55-.10*t,[-1.12,0,-.55],[1.12,2.12,.55])
    else:camera_box([1.1-.22*(t-3.5),1.85,4.6],[0,1.06,0],3.3,[-1.20,0,-.55],[1.20,2.12,.9])
with wave.open(str(root/'assets/audio/cinematics/summer_montage_081.wav'),'rb') as a,wave.open(str(root/'assets/audio/cinematics/romantic_montage_085.wav'),'rb') as b:
    assert a.getframerate()==b.getframerate()==44100 and b.getnframes()==38*44100
    assert a.getnchannels()==b.getnchannels() and a.getsampwidth()==b.getsampwidth()==2
    assert a.readframes(a.getnframes())==b.readframes(25*44100)
    data=np.frombuffer(b.readframes(13*44100),dtype='<i2').astype(int);assert 0<np.max(abs(data))<32767
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={'project.godot','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/jun_model_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
assert changed==version|{'README.md','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd'},changed
for n in version-{'scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}:assert now[n]==old[n].replace(b'0.8.4',b'0.8.5')
prior=old['scripts/cinematics/summer_preview.gd'].decode()
for func in ['_apply_walk','_sync_audio','_toggle_play','_restart','_seek','_drag_started','_drag_ended','_change_rate','_toggle_mute','_step_frame','_request_skip','_cancel_skip','_return_menu','_build_interface','_button','_input']:
    def chunk(s):return s.split('func '+func+'(')[1].split('\nfunc ')[0].strip()
    assert chunk(prior)==chunk(preview),func
for n in ['scripts/cinematics/summer_montage.gd','scenes/cinematics/summer_preview.tscn','scripts/player/jun_model.gd','scripts/player/jun_face_rig.gd','scenes/characters/jun_model.tscn','scenes/characters/dawn_final_model.tscn','data/chapters/chapter_01.json']:assert old[n]==now[n]
refs=set()
for f in root.rglob('*'):
    if f.suffix not in {'.gd','.tscn','.godot','.gdshader'}:continue
    for r in re.findall(r'res://[^"\n]+',f.read_text()):
        if (root/r[6:]).is_file():refs.add(r)
        elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r):raise AssertionError((f,r))
print(f'2281 instantes da linha do tempo; 782 amostras de enquadramento aproximado; 202 soluções analíticas de alcance (erro máximo {max_residual:.2e}; extensão máxima {max_extension:.1%}); WAV 38 s com 25 s iniciais idênticos; {len(refs)} referências existentes.')
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} modificados; {len(now)-len(old)} novos (inclui documentação); 0 excluídos.')
for check in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
    print('PASS '+check,flush=True)
print('6/6 regressões offline. Não testa compilação Godot, contato visual, deformações, renderização, som percebido ou FPS.')
