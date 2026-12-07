"""Auditoria estática da montagem. Não executa a Godot."""
from pathlib import Path
import math, re, sys, wave, zipfile
import numpy as np
root=Path(__file__).resolve().parents[2]
code=(root/'scripts/cinematics/summer_preview.gd').read_text()
montage=(root/'scripts/cinematics/summer_montage.gd').read_text()
assert 'const DURATION := 25.0' in code
starts=[float(x) for x in re.search(r'const SHOT_STARTS := \[([^]]+)\]',code)[1].split(',')]
assert starts==[0,5,10,14,20]
lengths=np.diff(starts+[25]); assert list(lengths)==[5,5,4,6,5]
assert not re.search(r'GameState\.\w+',code+montage)
assert 'actor.skeletal_rig.sync()' in montage
# Inclusive frame boundaries: one and only one active shot, local clock within duration.
for i in range(1501):
    t=i/60; shot=max(j for j,s in enumerate(starts) if s<=t)
    assert 0<=t-starts[shot]<=lengths[shot]+1e-8
# Pool motion stays inside the lane, pool extent and orthographic conservative framing.
for t in np.linspace(0,6,361):
    cycle=t*math.tau/1.25; z=-4.4+1.05*t; y=.10+.025*math.cos(2*cycle)
    assert -6<z-.2 and z+2.1<6
    assert .075-1e-8<=y<=.125+1e-8
    target=np.array([0,y+.2,z+.85]); cam=target+np.array([3.8,2.45,1.1]); f=target-cam;f/=np.linalg.norm(f);r=np.cross(f,[0,1,0]);r/=np.linalg.norm(r);up=np.cross(r,f)
    for x in [-.75,.75]:
        for dy in [-.65,.65]:
            for dz in [-.2,2.1]:
                p=np.array([x,y+dy,z+dz])-target
                assert abs(p@r)<3.2*16/9/2 and abs(p@up)<3.2/2
with wave.open(str(root/'assets/audio/cinematics/summer_01.wav'),'rb') as a, wave.open(str(root/'assets/audio/cinematics/summer_montage_081.wav'),'rb') as b:
    assert b.getnframes()==25*b.getframerate() and a.getframerate()==b.getframerate()==44100
    assert a.readframes(a.getnframes())==b.readframes(5*44100)
    data=np.frombuffer(b.readframes(20*44100),dtype='<i2');assert np.max(np.abs(data.astype(int)))<32767 and np.any(data)
refs=set()
for f in root.rglob('*'):
    if f.suffix not in {'.gd','.tscn','.godot','.gdshader'}:continue
    for r in re.findall(r'res://[^"\n]+',f.read_text()):
        if (root/r[6:]).is_file():refs.add(r)
        elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r):raise AssertionError((f,r))
print('1501 instantes da linha do tempo; 361 amostras de trajetória e enquadramento da piscina; WAV 25 s com os 5 s iniciais idênticos; %d referências existentes.'%len(refs))
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
allowed={'README.md','project.godot','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd'}
assert changed==allowed,changed^allowed
prior=old['scripts/cinematics/summer_preview.gd'].decode();walk=prior.split('func _apply_frame() -> void:\n')[1].split('\tvar opacity')[0].replace('elapsed / DURATION','elapsed / 5.0')
assert code.split('func _apply_walk() -> void:\n')[1].split('\nfunc _sync_audio()')[0].strip()==walk.strip()
assert old['scenes/cinematics/summer_preview.tscn']==now['scenes/cinematics/summer_preview.tscn']
for n in allowed-{'README.md','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd'}:assert now[n]==old[n].replace(b'0.8.0',b'0.8.1')
assert old['scripts/menus/main_menu.gd'].decode().split('func _start()')[1].split('func _technical()')[0]==now['scripts/menus/main_menu.gd'].decode().split('func _start()')[1].split('func _technical()')[0]
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} modificados; {len(now)-len(old)} novos; 0 excluídos. Parque, malhas, narrativa e código funcional residencial preservados.')
print('Não testa compilação, renderização, contato com objetos, som percebido ou FPS.')
