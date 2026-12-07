"""Static geometry, scene references and approved-base integrity. Not a Godot runtime test."""
from pathlib import Path
import re, sys, json, zipfile, math, subprocess
import numpy as np
root=Path(__file__).resolve().parents[2]
meshes=list((root/'assets/characters/jun/meshes').glob('*.obj'))
assert len(meshes)==55
verts=faces=0
for p in meshes:
    lines=p.read_text().splitlines()
    v=np.array([list(map(float,l.split()[1:])) for l in lines if l.startswith('v ')])
    n=np.array([list(map(float,l.split()[1:])) for l in lines if l.startswith('vn ')])
    f=np.array([[int(k.split('/')[0])-1 for k in l.split()[1:]] for l in lines if l.startswith('f ')])
    assert v.shape==n.shape and np.isfinite(v).all() and np.isfinite(n).all(),p
    assert f.ndim==2 and f.shape[1]==3 and f.min()>=0 and f.max()<len(v),p
    assert np.all(np.linalg.norm(n,axis=1)>.9),p
    verts+=len(v);faces+=len(f)
print(f'{len(meshes)} OBJ; {verts} vértices; {faces} triângulos; índices e normais finitos.')
refs=set()
for p in root.rglob('*'):
    if p.suffix in {'.gd','.tscn','.godot','.gdshader'}:
        for r in re.findall(r'res://[^"\n]+',p.read_text()):
            if (root/r[6:]).is_file(): refs.add(r)
            elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r): raise AssertionError((p,r))
for name in ['jun_model','jun_model_preview']:
    s=(root/'scenes/characters'/f'{name}.tscn').read_text(); ids=set(re.findall(r'^\[(?:ext_resource|sub_resource).*?id="([^"]+)"',s,re.M)); assert int(re.search(r'load_steps=(\d+)',s)[1])==len(ids)+1
    assert set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',s))<=ids
    paths=set()
    for h in re.findall(r'^\[node .*\]$',s,re.M):
        name=re.search(r'name="([^"]+)"',h)[1]; parent=re.search(r'parent="([^"]+)"',h)
        if not parent: path='.'
        else:
            assert parent[1] in paths,(name,parent[1]);path=name if parent[1]=='.' else parent[1]+'/'+name
        assert path not in paths;paths.add(path)
print(f'{len(refs)} referências internas existentes; hierarquias e recursos de Jun conferidos.')
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={'project.godot','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn'}
allowed=version|{'README.md','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/core/scene_router.gd','data/characters/characters.json','scenes/characters/README.md'}
assert changed==allowed,(changed^allowed)
for p in version: assert now[p]==old[p].replace(b'0.8.1',b'0.8.2')
a=json.loads(old['data/characters/characters.json']);b=json.loads(now['data/characters/characters.json']);assert a['characters'][:3]==b['characters'][:3]
assert b['characters'][3]['height_m']==1.76
assert old['scripts/menus/main_menu.gd'].decode().split('func _start()')[1].split('func _technical()')[0]==now['scripts/menus/main_menu.gd'].decode().split('func _start()')[1].split('func _technical()')[0]
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; {len(now)-len(old)} novos; 0 excluídos (contagem antes do relatório final).')
checks=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for check in checks:
    subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
print('6/6 rotinas de regressão anteriores concluídas. Godot não executada.')
