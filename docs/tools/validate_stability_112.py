"""Auditoria estática/independente da 0.11.2. Não executa Godot.
Uso: python docs/tools/validate_stability_112.py /caminho/base_0.11.1.zip
"""
from pathlib import Path
from collections import namedtuple
import re,sys,zipfile,subprocess,os,itertools,math
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys() <= now.keys()
changed={n for n in old if old[n]!=now[n]}
protected=[n for n in old if n.startswith(('assets/','data/','scenes/','scripts/ui/','scripts/cinematics/','scripts/interaction/','scripts/camera/')) and n!='scenes/chapter_01/house_complete.tscn' or n in ['default_bus_layout.tres','docs/house_layout.json','scripts/core/game_state.gd','scripts/core/window_display.gd','scripts/core/audio_settings.gd','scripts/core/access_settings.gd','scripts/core/save_system.gd','scripts/player/player_controller.gd','scripts/player/breakfast_pose.gd','scripts/dialogue/steve_departure.gd']]
assert all(old[n]==now[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos originais idênticos; {len(changed)} modificados; {len(now)-len(old)} acrescentados; {len(protected)} protegidos; 0 excluídos.')
def code(n, prior=False):return (old if prior else now)[n].decode()
def player(name,prior=False):return code('scripts/player/'+name+'.gd',prior)
def fn(s,name):return s.split('func '+name+'(',1)[1].split('\nfunc ',1)[0].strip('\n')
# Executa, em Python, as ramificações de influência extraídas dos dois códigos.
# Mesma smoothstep para ambos; não é uma comparação de precisão de float32 no motor.
Vec2=namedtuple('Vec2','x y'); Point=namedtuple('Point','x y z')
def smoothstep(a,b,v):
    t=max(0.,min(1.,(v-a)/(b-a)));return t*t*(3-2*t)
class Groups(set):
    def is_in_group(self,n):return n in self
base={'Vector2i':Vec2,'Vector3':lambda *a:a,'Vector4':lambda *a:a,'smoothstep':smoothstep,'hips':[6,12],'knees':[7,13],'ankles':[8,14],'wrists':[5,11],'elbows':[4,10],'shoulders':[3,9],'KNEE_Y':.4,'ELBOW_Y':1.05}
def compile_func(s,name,params,extra=None):
    body=fn(s,name).split('\n',1)[1]
    body=re.sub(r'(?m)^(\s*)var (\w+)(?::\s*\w+)?\s*:?=\s*',r'\1\2 = ',body)
    body=body.replace('.begins_with(','.startswith(').replace('.ends_with(','.endswith(')
    ns={**base,**(extra or {})};exec('def test('+params+'):\n'+body,ns);return ns['test']
def mesh_nodes(scene):
    for line in code('scenes/characters/'+scene+'.tscn').splitlines():
        if line.startswith('[node ') and 'type="MeshInstance3D"' in line:
            name=re.search(r'name="([^"]+)"',line)[1];parent=re.search(r'parent="([^"]+)"',line)[1]
            groups=re.search(r'groups=\[(.*?)\]',line)
            yield name,parent,Groups(re.findall(r'"([^"]+)"',groups[1])) if groups else Groups()
ys=sorted(set([i/100 for i in range(-30,251)]+[.76-.08,.70-.08,1.23,.89,.67,.20,1.06,.80,2.02,1.73,1.12,1.07,.24]))
points=[Point(x,y,0) for x in [-.5,0,.5] for y in ys]
checks=0
for scene,h in [('makoto_model',.76),('steve_model',.70)]:
    a=compile_func(player('family_skeletal_model',True),'_influence','n,is_head,p',{'hip_y':h});b=compile_func(player('family_skeletal_model'),'_influence','part,p',{'hip_y':h});c=compile_func(player('family_skeletal_model'),'_classify','n,is_head')
    for name,parent,_ in mesh_nodes(scene):
        tag=c(name,parent=='Head')
        for p in points:
            assert a(name,parent=='Head',p)==b(tag,p),(scene,name,p);checks+=1
for name,parent,_ in mesh_nodes('jun_model'):
    if parent=='Head' or parent.startswith('Head/'):continue
    a=compile_func(player('jun_model',True),'_influence','part,p');b=compile_func(player('jun_model'),'_influence','part,p');c=compile_func(player('jun_model'),'_classify','part');tag=c(name)
    for p in points:
        assert a(name,p)==b(tag,p),(name,p);checks+=1
# Todas as combinações de grupos, além dos grupos efetivos, para testar precedência.
a=compile_func(player('creature_model',True),'_influence','source,point');b=compile_func(player('creature_model'),'_influence','part,point');c=compile_func(player('creature_model'),'_classify','source')
groups=['Head','Neck','ArmL','ArmR','HandL','HandR','LegL','LegR','FootL','FootR']
sets=[g for _,_,g in mesh_nodes('creature_model')]+[Groups(g for g,bit in zip(groups,bits) if bit) for bits in itertools.product([0,1],repeat=len(groups))]
for g in sets:
    tag=c(g)
    for y in ys:
        p=Point(0,y,0);assert a(g,p)==b(tag,p),(g,p);checks+=1
for name in ['family_skeletal_model','jun_model','creature_model','dawn_skeletal_rig']:
    a,b=player(name,True),player(name)
    for expr in ['indices','weights']:
        assert re.findall(rf'{expr}\[v \* 4 \+ \d\] = [^\n]+',a)==re.findall(rf'{expr}\[v \* 4 \+ \d\] = [^\n]+',b),name
    assert re.findall(r'\b(?:points|normals)\[v\] = [^\n]+',a)==re.findall(r'\b(?:points|normals)\[v\] = [^\n]+',b),name
face0,face1=player('jun_face_rig',True),player('jun_face_rig')
assert fn(face0,'_surface_z')==fn(face1,'_surface_z')
assert fn(face0,'_target_vertex').replace('pose: int)','pose: int, base_depth: float)').replace('_surface_z(p.x, p.y)','base_depth')==fn(face1,'_target_vertex')
assert 'depths[i] = _surface_z(points[i].x, points[i].y)' in face1
assert re.findall(r'var d[xy] := [^\n]+',face0)==re.findall(r'var d[xy] := [^\n]+',face1)
print(f'{checks:,} comparações de ramificações/pesos (modelo Python, sem divergências); 32 atribuições de índices/pesos preservadas; fórmulas faciais preservadas.')
route='scripts/dialogue/breakfast_sequence.gd'
assert code(route,True).replace('static var route_grid: AStarGrid2D\nstatic var route_boxes: Array = []\n','')==code(route).replace('MemoryLifecycle.','')
print('Grade, obstáculos, seleção e compressão das rotas idênticos; apenas propriedade do cache mudou.')
# Valida limites e políticas de vida útil com um modelo de descarte.
m=code('scripts/core/memory_lifecycle.gd');assert 'const BATCH := 16' in m and 'if stable_frames < 8:' in m
policies={
 'opening_story':(True,False,True,True,False),'summer_preview':(True,False,True,True,False),
 'dawn_bedroom':(True,True,False,False,True),'hallway':(True,True,False,False,True),'living_kitchen':(True,True,False,False,True),
 'main_menu':(False,False,False,False,False),'house_complete':(False,False,False,False,False),
 'jun_model_preview':(False,False,True,True,False),'family_model_preview':(False,True,False,False,True),
 'breakfast_preview':(True,True,False,False,True),'dawn_model_preview':(True,False,False,False,False),'technical_room':(True,False,False,False,False),
 'creature_model_preview':(False,False,False,False,False)}
# Deriva as variáveis e predicados diretamente do GDScript.
vars=re.findall(r'\tvar (home|cinema|family_lab|dawn_lab|jun_lab) := ([^\n]+)',m)
conditions={name:cond for cond,name in re.findall(r'\tif (.+?) and _release_batch\((\w+),',m)}
conditions['route']=re.search(r'\tif (.+?) and route_grid != null:',m)[1]
for scene,expected in policies.items():
    env={'scene':scene,'RESIDENTIAL':['dawn_bedroom','hallway','living_kitchen'],'CINEMATIC':['opening_story','summer_preview']}
    for name,expr in vars:env[name]=eval(expr,{},env)
    keep=tuple(not eval(conditions[n],{},env) for n in ['dawn_meshes','family_meshes','jun_meshes','jun_faces','route'])
    assert keep==expected,(scene,keep,expected)
    counts=[256,512,256,64,1]
    steps=0
    while any(n and not k for n,k in zip(counts,keep)):
        for i,(n,k) in enumerate(zip(counts,keep)):
            if n and not k:counts[i]=max(0,n-16);break
        steps+=1;assert steps<=69
    assert counts==[n if k else 0 for n,k in zip([256,512,256,64,1],keep)]
router=code('scripts/core/scene_router.gd');assert '_keep_prepared(str(path))' in router and 'ResourceLoader.load_threaded_get(path)' in router and 'trim_countdown = 8' in router
assert 'prepare_initial_menu()' in code('scripts/menus/main_menu.gd')
print(f'{len(policies)} políticas de cache conferidas, sem descartar famílias necessárias à cena atual; lotes de até 16 referências.')
probe=code('scripts/core/performance_probe.gd');oldprobe=code('scripts/core/performance_probe.gd',True)
header=lambda s,name:re.findall(rf'{name}\.store_csv_line\(PackedStringArray\(\[(.*?)\]\)\)',s)[0].replace('"','').split(', ')
assert header(probe,'frames')==header(oldprobe,'frames')
assert header(probe,'samples')[:20]==header(oldprobe,'samples') and len(header(probe,'samples'))==33
assert len(re.findall(r'\bstr\(',fn(probe,'_sample')))==32 and ', scene,' in fn(probe,'_sample')
assert 'if write_error:' in probe and probe.index('if write_error:') < probe.index('times.clear()',probe.index('if write_error:'))
assert 'resume_after_export = long_mode and reason == "parte_automatica"' in probe
assert 'previous_export_gap_ms' in probe and 'cache_counts_at_end' in probe
assert 'FRAME_LIMIT_60 := 16.67' in probe and 'FRAME_LIMIT_30 := 33.33' in probe
# Modelo dos limites, sem simular o custo de exportação.
for fps in [30,60,144,240,1000]:
    t=0;parts=0;frames=0
    while t<3600-1e-8:
        duration=min(300,120000/fps,3600-t)
        assert duration<=300 and duration*fps<=120000+1e-6
        t+=duration;parts+=1;frames+=round(duration*fps)
    assert math.isclose(t,3600) and frames==fps*3600
    print(f'Modelo sessão longa {fps} FPS: {parts} partes, {frames} intervalos (sem lacunas de exportação).')
refs=set();scene_count=0
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',code(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
    if n.endswith('.tscn'):
        scene_count+=1
        ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',code(n)))
        uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',code(n)))
        assert uses<=ids,(n,uses-ids)
print(f'{len(refs)} referências internas, {scene_count} tabelas de recursos; CSV de quadros compatível, 13 colunas novas no monitor.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL',flush=True)
    if result.returncode: print((result.stdout+result.stderr)[-400:])
