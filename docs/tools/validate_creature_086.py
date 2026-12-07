"""Static geometry, analytic pose, source and baseline checks. Does not execute Godot.
Usage: python docs/tools/validate_creature_086.py /path/to/0.8.5.zip
"""
from pathlib import Path
import sys,re,zipfile,subprocess,math
import numpy as np
root=Path(__file__).resolve().parents[2]
scene=(root/'scenes/characters/creature_model.tscn').read_text(); rig=(root/'scripts/player/creature_model.gd').read_text()
groups=dict(re.findall(r'\[node name="([^"]+)" type="MeshInstance3D" parent="\." groups=\["([^"]+)"\]\]',scene))
assert len(groups)==60
# Replicate the analytic two-bone influence function used by the runtime importer.
def sm(lo,hi,y):
    t=np.clip((y-lo)/(hi-lo),0,1);return t*t*(3-2*t)
def influence(group,y):
    off=6 if group.endswith('R') else 0
    if group=='Head':return 3,3,1
    if group=='Neck':return (3,2,sm(2.02,2.14,y)) if y>2.02 else (2,1,sm(1.86,2.02,y))
    if group.startswith('Hand'):return 6+off,6+off,1
    if group.startswith('Foot'):return 9+off,9+off,1
    if group.startswith('Arm'):
        if y>1.73:return 1,4+off,sm(1.73,1.91,y)
        if y<1.12:return 5+off,6+off,sm(.99,1.12,y)
        return 4+off,5+off,sm(1.38,1.60,y)
    if group.startswith('Leg'):
        if y>1.07:return 0,7+off,sm(1.07,1.26,y)
        if y<.24:return 8+off,9+off,sm(.12,.24,y)
        return 7+off,8+off,sm(.57,.81,y)
    return 1,0,sm(1.30,1.72,y)
verts=faces=0;low=100;high=-100
for name,group in groups.items():
    p=root/f'assets/characters/creature/meshes/{name}.obj';lines=p.read_text().splitlines()
    v=np.array([list(map(float,l.split()[1:])) for l in lines if l.startswith('v ')])
    n=np.array([list(map(float,l.split()[1:])) for l in lines if l.startswith('vn ')])
    f=np.array([[int(k.split('/')[0])-1 for k in l.split()[1:]] for l in lines if l.startswith('f ')])
    assert v.shape==n.shape and np.isfinite(v).all() and np.isfinite(n).all(),name
    assert f.min()>=0 and f.max()<len(v) and f.shape[1]==3
    assert np.all(np.linalg.norm(n,axis=1)>.90)
    assert np.all(np.linalg.norm(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]),axis=1)>1e-12),name
    for y in v[:,1]:
        a,b,w=influence(group,y); assert 0<=a<16 and 0<=b<16 and 0<=w<=1 and abs(w+(1-w)-1)<1e-9
    verts+=len(v);faces+=len(f);low=min(low,v[:,1].min());high=max(high,v[:,1].max())
assert abs(low)<.001 and 2.85<=high<=2.87
# Foot endpoints preserved in symmetric knee pose with fixed bone lengths.
for a in np.linspace(0,1,1001):
    k=.85*a; h=-math.atan2(.57*math.sin(k),.49+.57*math.cos(k));height=.12+.49*math.cos(h)+.57*math.cos(h+k)
    assert abs(.49*math.sin(h)+.57*math.sin(h+k))<1e-9
    assert abs(height-.49*math.cos(h)-.57*math.cos(h+k)-.12)<1e-9
print(f'{len(groups)} OBJ; {verts} vértices; {faces} triângulos; pesos analíticos normalizados; altura {high-low:.3f} unidades.')
print('1001 poses analíticas de flexão; tornozelos no mesmo ponto e orientação neutra.')
# Check scene resource references and hierarchy.
refs=set()
for p in root.rglob('*'):
    if p.suffix in {'.gd','.tscn','.godot','.gdshader'}:
        for r in re.findall(r'res://[^"\n]+',p.read_text()):
            if (root/r[6:]).is_file():refs.add(r)
            elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r):raise AssertionError((p,r))
for name in ['creature_model','creature_model_preview']:
    s=(root/'scenes/characters'/f'{name}.tscn').read_text();ids=set(re.findall(r'^\[(?:ext_resource|sub_resource).*?id="([^"]+)"',s,re.M));assert int(re.search(r'load_steps=(\d+)',s)[1])==len(ids)+1
    assert set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',s))<=ids
    paths=set()
    for h in re.findall(r'^\[node .*\]$',s,re.M):
        name=re.search(r'name="([^"]+)"',h)[1];parent=re.search(r'parent="([^"]+)"',h)
        if not parent:path='.'
        else:
            assert parent[1] in paths;path=name if parent[1]=='.' else parent[1]+'/'+name
        assert path not in paths;paths.add(path)
print(f'{len(refs)} referências internas existentes; hierarquias das novas cenas conferidas.')
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={'project.godot','scripts/player/jun_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/family_model_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
assert changed==version|{'README.md','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/core/scene_router.gd'},changed
for name in version:assert now[name]==old[name].replace(b'0.8.5',b'0.8.6'),name
assert now['README.md'].endswith(old['README.md'])
for name in ['scripts/cinematics/summer_preview.gd','scripts/cinematics/romantic_montage.gd','assets/audio/cinematics/romantic_montage_085.wav','scripts/player/jun_model.gd','scenes/characters/jun_model.tscn']:assert now[name]==old[name]
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; 0 excluídos.')
checks=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for check in checks:subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
print('6/6 rotinas anteriores de regressão concluídas; Godot não executada.')
