"""Verificação estática e geométrica, sem execução do motor."""
from pathlib import Path
import math, re, sys, wave, zipfile, subprocess
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
scene=(ROOT/'scenes/cinematics/summer_preview.tscn').read_text()
code=(ROOT/'scripts/cinematics/summer_preview.gd').read_text()
menu=(ROOT/'scripts/menus/main_menu.gd').read_text()
assert 'const DURATION := 5.0' in code and 'const WALK_SPEED := 1.15' in code
assert not re.search(r'GameState\.\w+',code)
assert 'dawn.apply_outfit("casual")' in code and 'dawn.update_pose(0.0, WALK_SPEED, false)' in code
assert 'GameState.reset_session()' in menu and 'SceneRouter.open(SceneRouter.BEDROOM)' in menu
assert '%SummerButton.pressed.connect(_summer_preview)' in menu
for ref in ['ExtResource','SubResource']:
    found=set(re.findall(rf'{ref}\("([^"]+)"\)',scene))
    tag='ext_resource' if ref=='ExtResource' else 'sub_resource'
    defs=set(re.findall(rf'\[{tag} [^\n]*id="([^"]+)"\]',scene))
    assert found<=defs,found-defs
nodes=re.findall(r'\[node name="([^"]+)"[^\n]*\]',scene)
assert len(nodes)==len(set(nodes))
meshes=re.findall(r'\[node name="([^"]+)" type="MeshInstance3D" parent="Park"\]\nposition = Vector3\(([^)]+)\)\nrotation = Vector3\(([^)]+)\)\nscale = Vector3\(([^)]+)\)',scene)
assert len(meshes)==199
objects={n:(np.array(list(map(float,p.split(',')))),np.array(list(map(float,s.split(',')))) ) for n,p,r,s in meshes}
# Sweep the straight path against decorative objects; conservatively assume 0.60 horizontal radius.
# Camera framing: conservative model box 1.3 m wide/deep, 2.0 high; test all corners.
for t in np.linspace(0,5,301):
    z=-2.875+1.15*t
    for n,(p,s) in objects.items():
        if n=='Ground' or n.startswith('Path'): continue
        gap=math.hypot(max(0,abs(p[0])-s[0]/2),max(0,abs(p[2]-z)-s[2]/2))
        assert gap>=.60,(n,t,gap)
    target=np.array([0,.92,z+.22]); camera=target+np.array([5.6-1.1*t/5,3.2-.3*t/5,5+.6*t/5]); forward=(target-camera);forward/=np.linalg.norm(forward)
    right=np.cross(forward,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,forward)
    size=5.7-.8*t/5
    for dx in [-.65,.65]:
        for dy in [0,2.0]:
            for dz in [-.65,.65]:
                p=np.array([dx,dy,z+dz])-target
                assert abs(p@right)<size*16/9/2 and abs(p@up)<size/2
print('301 amostras: trajetória de 5,75 unidades, folga de 0,60 e enquadramento ortográfico conservador 16:9. OK (matemático).')
with wave.open(str(ROOT/'assets/audio/cinematics/summer_01.wav'),'rb') as wav:
    assert wav.getnframes()==5*wav.getframerate() and wav.getnchannels()==1
    samples=np.frombuffer(wav.readframes(wav.getnframes()),dtype='<i2').astype(float)
    assert np.max(np.abs(samples))<32767 and np.any(samples)
print('WAV original: 5 s, 44,1 kHz mono, sem saturação digital.')
refs=set()
for f in ROOT.rglob('*'):
    if f.suffix not in {'.gd','.tscn','.godot','.gdshader'}: continue
    for r in re.findall(r'res://[^"\n]+',f.read_text()):
        if (ROOT/r[6:]).is_file(): refs.add(r)
        elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r): raise AssertionError((f,r))
print(f'{len(refs)} referências únicas de recursos existentes; IDs locais da nova cena conferidos.')
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        assert z.testzip() is None
        previous={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
    current={p.relative_to(ROOT).as_posix():p.read_bytes() for p in ROOT.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
    changed={n for n in previous if current[n]!=previous[n]}
    expected={'README.md','project.godot','scripts/core/scene_router.gd','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scenes/cinematics/README.md','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
    assert changed==expected,changed^expected
    for n in expected & {'project.godot','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}:
        assert current[n]==previous[n].replace(b'0.7.9',b'0.8.0'),n
    assert previous.keys()<=current.keys()
    assert menu.split('func _start()')[1].split('func _technical()')[0]==previous['scripts/menus/main_menu.gd'].decode().split('func _start()')[1].split('func _technical()')[0]
    print(f'Base: {len(previous)-len(changed)}/{len(previous)} arquivos intactos, {len(changed)} modificados, {len(current)-len(previous)} novos (contagem no momento da auditoria), 0 excluídos.')
print('Sem execução da Godot: compilação, importação, áudio, visibilidade e FPS ainda requerem teste local.')
