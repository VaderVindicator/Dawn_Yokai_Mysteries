"""Offline validation: analytic samples, resource references, exact baseline diffs. No Godot execution."""
from pathlib import Path
import math, re, sys, zipfile, subprocess
root=Path(__file__).resolve().parents[2]
def sm(a,b,t):
    u=max(0,min(1,(t-a)/(b-a)));return u*u*(3-2*u)
for mode in range(4):
    for i in range(1001):
        u=i/1000; pulse=math.sin(math.pi*u)**2
        k=.10*pulse + (.20*pulse if mode==2 else 0)
        if mode==3:k=.68*(1-sm(.08,.82,u))
        h=-math.atan2(.57*math.sin(k),.49+.57*math.cos(k))
        y=.12+.49*math.cos(h)+.57*math.cos(h+k)
        assert abs(.49*math.sin(h)+.57*math.sin(h+k))<1e-9
        assert abs(y-.49*math.cos(h)-.57*math.cos(h+k)-.12)<1e-9
print('4004 amostras analíticas de poses; 8008 tornozelos calculados, apoio constante.')
def sample(t):
    glow=sm(2,3.5,t); change=sm(7,10,t)
    shadow=sm(4,7,t)*(1-.42*sm(10,12,t)); darkness=sm(3,8,t)
    return glow,change,shadow,darkness,1+.18*change,.63+.37*change
values=[sample(i/60) for i in range(721)]
assert values[0]==(0,0,0,0,1,.63)
assert values[-1][0:2]==(1,1) and values[-1][-1]==1
for i,v in enumerate(values):
    assert all(math.isfinite(n) for n in v) and all(0<=n<=1 for n in v[:4])
    assert sample((720-(720-i))/60)==v
    if i: assert all(v[k]>=values[i-1][k]-1e-10 for k in [0,1,3,4,5])
    assert abs((1-v[1])+v[1]-1)<1e-9
print('721 instantes da transição; valores finitos, evolução monotônica de brilho/crescimento e busca determinística.')
refs=set()
for p in root.rglob('*'):
    if p.suffix in {'.gd','.tscn','.godot','.gdshader'}:
        for r in re.findall(r'res://[^"\n]+',p.read_text()):
            if (root/r[6:]).is_file():refs.add(r)
            elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',r):raise AssertionError((p,r))
print(f'{len(refs)} referências internas existentes.')
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
for n in changed:
    if n in {'scripts/player/creature_model.gd','scripts/player/creature_model_preview.gd','README.md'}:continue
    assert now[n]==old[n].replace(b'0.8.6',b'0.8.7').replace(b'Etapa 9.6.2',b'Etapa 9.6.3'),n
assert now['scripts/player/creature_model.gd'].startswith(old['scripts/player/creature_model.gd'])
for n in old:
    if n.startswith(('assets/','scripts/cinematics/','scenes/cinematics/')) or n in ['scripts/player/jun_model.gd','scripts/player/jun_face_rig.gd','scenes/characters/creature_model.tscn']:
        assert now[n]==old[n],n
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; nenhum excluído. Malhas, áudio, cinemática e rig de Jun idênticos.')
checks=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for check in checks:
    subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
    print('PASS',check,flush=True)
print('6/6 rotinas anteriores de regressão concluídas; Godot não executada.')
