"""Auditoria offline das curvas e regressão de arquivos. Não executa a Godot."""
from pathlib import Path
import math, re, sys, zipfile, subprocess
P=Path(__file__).resolve().parents[2]
rig=(P/'scripts/player/jun_model.gd').read_text()
preview=(P/'scripts/player/jun_model_preview.gd').read_text()
# Verify the constants from source before mirroring the analytic solver.
for name,v in [('THIGH_LENGTH',.365),('SHIN_LENGTH',.27),('ANKLE_HEIGHT',.12)]:
 assert float(re.search(r'const '+name+r' = ([\d.]+)',rig)[1])==v
for snippet in ['var span := 0.50 if running else 0.38','var lift := 0.17 if running else 0.075','var stance := 0.38 if running else 0.60','var phase_value := progress * 2.0','0.755 - (0.065 if running else 0.035)','var dip := 0.006 * pulse','dip += 0.024 * pulse']:
 assert snippet in rig,snippet
A,B,ANK=.365,.27,.12
clamp=lambda x,lo,hi:max(lo,min(hi,x))
def foot(p,stance,span,lift):
 u=p%1
 if u<stance:return span*(.5-u/stance),0.
 q=(u-stance)/(1-stance);return -span*.5+span*q*q*(3-2*q),lift*math.sin(math.pi*q)**2
def solve(mode,p):
 if mode in [1,2]:
  run=mode==2; stance,span,lift=(.38,.50,.17) if run else (.60,.38,.075)
  feet=[foot(p*2+i*.5,stance,span,lift) for i in range(2)]
  height=.755-(.065 if run else .035)+min(f[1] for f in feet)*.5
 else:
  feet=[(0.,0.)]*2; height=.755-(.006+(.024 if mode==6 else 0))*math.sin(math.pi*p)**2
 for z,y in feet:height=min(height,ANK+y+math.sqrt(max(0,(A+B)**2-z*z)))
 result=[height]; err=0.
 for z,y in feet:
  down=height-ANK-y; raw=math.hypot(z,down)
  assert abs(A-B)<raw<=A+B+1e-12
  d=clamp(raw,abs(A-B)+.00001,A+B)
  h=math.atan2(-z,down)-math.acos(clamp((A*A+d*d-B*B)/(2*A*d),-1,1))
  k=math.acos(clamp((d*d-A*A-B*B)/(2*A*B),-1,1)); a=-h-k
  pz=-A*math.sin(h)-B*math.sin(h+k);py=height-A*math.cos(h)-B*math.cos(h+k)
  err=max(err,abs(pz-z),abs(py-(ANK+y)),abs(h+k+a))
  assert py>=ANK-1e-8 and k>=0 and k<math.pi
  result.extend([h,k,a]);assert all(math.isfinite(x) for x in result)
 return result,err
samples=0; max_error=0.
for mode in range(7):
 for i in range(1001):
  _,e=solve(mode,i/1000); max_error=max(e,max_error);samples+=1
 a,_=solve(mode,0);b,_=solve(mode,1);assert max(abs(x-y) for x,y in zip(a,b))<1e-6
assert max_error<1e-8
print(f'{samples} instantes / {samples*2} soluções de tornozelo; erro máximo {max_error:.3e}; 7/7 endpoints de pernas coincidem.')
# All prior model code retained byte-for-byte; facial script and meshes unchanged.
with zipfile.ZipFile(sys.argv[1]) as z:
 assert z.testzip() is None
 old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(P).as_posix():p.read_bytes() for p in P.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
version={'project.godot','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}
changed={n for n in old if old[n]!=now[n]}
assert changed==version|{'README.md','scripts/player/jun_model.gd','scripts/player/jun_model_preview.gd'},changed
for n in version:assert now[n]==old[n].replace(b'0.8.3',b'0.8.4').replace(b'Etapa 9.4.3',b'Etapa 9.4.4')
assert now['scripts/player/jun_model.gd'].startswith(old['scripts/player/jun_model.gd'])
assert now['README.md'].endswith(old['README.md'])
# New preview callbacks resolve and do not use global state.
funcs=set(re.findall(r'^func (\w+)\(',preview,re.M))
for callback in re.findall(r'\.connect\((_[a-z_]+)\)',preview):assert callback in funcs,callback
for callback in re.findall(r'jun\.call\("(\w+)"',preview):assert re.search(r'^func '+callback+r'\(',rig,re.M),callback
assert 'GameState.' not in '\n'.join(line.split('#',1)[0] for line in preview.splitlines())
refs=set()
for p in P.rglob('*'):
 if p.suffix not in {'.gd','.tscn','.godot','.gdshader'}:continue
 for ref in re.findall(r'res://[^"\n]+',p.read_text()):
  if (P/ref[6:]).is_file():refs.add(ref)
  elif re.search(r'\.(?:gd|tscn|obj|png|wav|json|svg|gdshader)$',ref):raise AssertionError((p,ref))
print(f'{len(refs)} referências internas; {len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; 0 excluídos.')
for check in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
 subprocess.run([sys.executable,str(P/check)],cwd=P,check=True,stdout=subprocess.DEVNULL)
 print('PASS '+check,flush=True)
print('6/6 regressões offline. Godot não executada; não há teste visual, de compilação, clipping ou FPS.')
