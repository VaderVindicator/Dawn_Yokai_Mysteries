"""Offline mathematical/static audit. Does not execute Godot or measure FPS."""
from pathlib import Path
import ast, math, re, sys, zipfile, subprocess
import numpy as np
from scipy.interpolate import PchipInterpolator
P=Path(__file__).resolve().parents[2]
rig=(P/'scripts/player/jun_model.gd').read_text(); facial=(P/'scripts/player/jun_face_rig.gd').read_text()
# Source-derived head profile (same as original generator).
face=np.array(ast.literal_eval((P/'docs/tools/generate_jun_082.py').read_text().split('face=')[1].split('\n')[0])); q=PchipInterpolator(np.linspace(0,1,len(face)),face,axis=0)(np.linspace(0,1,81)); front=PchipInterpolator(q[:,0],q[:,2:],axis=0)
profile=np.array([list(map(float,v.split(', '))) for v in re.findall(r'\tVector3\(([^)]+)\),',facial.split('const TARGETS')[0])]); assert profile.shape==(109,3)
def z(p, table=True):
 x,y=p[...,0],p[...,1]; a=np.stack([np.interp(y,np.linspace(-.29,.25,109),profile[:,i]) for i in range(3)],axis=-1) if table else front(y)
 return a[...,0]+a[...,2]*np.sqrt(np.maximum(.002,1-(x/np.maximum(.001,a[...,1]))**2))
def vertices(name):
 return np.array([list(map(float,l.split()[1:])) for l in (P/'assets/characters/jun/meshes'/f'{name}.obj').read_text().splitlines() if l.startswith('v ')])
def target(p,feature,side,pose):
 q=p.copy()
 if feature=='mouth':
  u=np.clip(p[:,0]/.056,-1,1); d=p[:,1]-(-.180+.018*u*u)
  if pose==0:q[:,0]*=1.18;q[:,1]=-.184+.035*u*u+d*1.55
  elif pose==1:q[:,0]*=.62;q[:,1]=-.178+d*(1+5.5*np.sqrt(np.maximum(0,1-u*u)))
  elif pose==2:q[:,1]=-.174+d
  else:return p.copy()
 elif feature=='brow':
  if pose==0:q[:,1]+=.009
  elif pose==1:q[:,1]+=.03
  elif pose==2:q[:,1]+=-.018+side*(p[:,0]-side*.142)*.30
  else:return p.copy()
 else:
  q[:,1]=.005+(p[:,1]-.005)*[.48,1.12,.68,.035][pose]
  if pose==2:q[:,1]+=side*(p[:,0]-side*.142)*.10
 q[:,2]=p[:,2]+z(q)-z(p)+np.minimum(.009,np.linalg.norm(q[:,:2]-p[:,:2],axis=1)*.12)
 return q
n=0; min_clear=1.0
for name,feature,side in [(s+f,f,k) for s,k in [('Left',-1),('Right',1)] for f in ['white','iris','pupil','spark','spark2','lash','brow']]+[('smile','mouth',0)]:
 p=vertices(name); targets=[p]+[target(p,feature,side,i) for i in range(4)]
 for i,a in enumerate(targets):
  for b in targets[i:]:
   for t in np.linspace(0,1,21):
    v=a*(1-t)+b*t; assert np.isfinite(v).all(); clearance=v[:,2]-z(v,False); min_clear=min(min_clear,float(clearance.min())); n+=len(v)
print(f'Morphs: {n:,} amostras de vértices em transições pareadas; menor folga analítica {min_clear:.6f}.')
# This is an analytic surface, not collision with the triangulated face, hair or clothes.
assert min_clear>-.001, min_clear
# Two-link test pose: knee flexion, pelvis compensation and fixed ankle endpoints.
for a in np.linspace(0,1,1001):
 t=.365;s=.27;k=.68*a;h=-math.atan2(s*math.sin(k),t+s*math.cos(k));height=.12+t*math.cos(h)+s*math.cos(h+k)
 assert abs(t*math.sin(h)+s*math.sin(h+k))<1e-12
 assert abs(height-t*math.cos(h)-s*math.cos(h+k)-.12)<1e-12
print('1001 amostras da flexão; tornozelos fixos e altura compensada.')
# Bone indices and normalized two-weight influences, actual source mesh coordinates.
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
weights=0
for p in (P/'assets/characters/jun/meshes').glob('*.obj'):
 name=p.stem
 if not name.startswith(('forearm','sleeve','cuff','leg','shirt','school_shirt','overshirt','hip','belt','tie','collar','shoe','sole')):continue
 v=vertices(name); y=v[:,1]; w=np.ones(len(v));
 if name.startswith('leg'):
  w=np.where(y>.67,smooth(.67,.785,y),np.where(y<.20,smooth(.10,.20,y),smooth(.31,.47,y)))
 elif name.startswith(('forearm','sleeve','cuff')):
  w=np.where(y>1.06,smooth(1.06,1.19,y),np.where(y<.80,smooth(.70,.80,y),smooth(.88,1.00,y)))
 elif not name.startswith(('hip','belt','shoe','sole')): w=smooth(.82,1.00,y)
 assert np.all((w>=0)&(w<=1)) and np.allclose(w+1-w,1);weights+=len(w)
print(f'{weights:,} vértices OBJ corporais: pesos analíticos normalizados.')
assert rig.count('_add_bone("')==9 # 3 + 6 mirrored definitions
assert 'Skin.new()' in rig and 'set_bone_rest' in rig and 'rest_global[i].affine_inverse()' in rig
assert 'Mesh.BLEND_SHAPE_MODE_NORMALIZED' in facial
# File regression: strictly version labels plus the two Jun scripts and README.
with zipfile.ZipFile(sys.argv[1]) as old_zip:
 assert old_zip.testzip() is None
 old={n.split('/',1)[1]:old_zip.read(n) for n in old_zip.namelist() if not n.endswith('/')}
now={p.relative_to(P).as_posix():p.read_bytes() for p in P.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}; version={'project.godot','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}
assert changed==version|{'README.md','scripts/player/jun_model.gd','scripts/player/jun_model_preview.gd'},changed
for n in version:assert now[n]==old[n].replace(b'0.8.2',b'0.8.3').replace(b'Etapa 9.4.2',b'Etapa 9.4.3')
refs=set()
for p in P.rglob('*'):
 if p.suffix not in {'.gd','.tscn','.godot','.gdshader'}:continue
 for ref in re.findall(r'res://[^"\n]+',p.read_text()):
  if (P/ref[6:]).is_file():refs.add(ref)
  elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',ref):raise AssertionError((p,ref))
print(f'{len(refs)} referências internas existentes; {len(old)-len(changed)}/{len(old)} anteriores intactos, {len(changed)} modificados, 0 excluídos.')
checks=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for check in checks:
 subprocess.run([sys.executable,str(P/check)],cwd=P,check=True,stdout=subprocess.DEVNULL)
 print('PASS '+check,flush=True)
print('6/6 regressões estáticas. Godot não executada.')
