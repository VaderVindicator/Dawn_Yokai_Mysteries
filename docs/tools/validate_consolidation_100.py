"""Auditoria estática de 0.10.0 contra ZIP 0.9.9. Não executa a Godot."""
from pathlib import Path
import os,re,sys,subprocess,zipfile
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
read=lambda n:now[n].decode()
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
functional={'scripts/core/scene_router.gd','scripts/interaction/house_area.gd','scripts/interaction/hallway_preview.gd','scripts/interaction/living_kitchen.gd','scripts/player/dawn_skeletal_rig.gd','scripts/player/family_skeletal_model.gd'}
version={n for n in old if Path(n).suffix in ('.gd','.tscn','.godot') and b'0.9.9' in old[n]}
assert changed==functional|version|{'README.md'},changed
assert set(now)-set(old)<= {'docs/tools/validate_consolidation_100.py','documentation/ACEITACAO_1010.md','documentation/VALIDACAO_100.txt'}
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/')) and n not in version or n.startswith('scripts/core/') and n!='scripts/core/scene_router.gd' or n.startswith('scripts/ui/') or n in ('scripts/player/player_controller.gd','scripts/player/bedroom_prototype.gd','scripts/dialogue/breakfast_sequence.gd','scripts/dialogue/wakeup_sequence.gd','scripts/dialogue/steve_departure.gd','scripts/interaction/animated_door.gd','default_bus_layout.tres')]
assert all(old[n]==now[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; {len(now)-len(old)} novos; {len(protected)} protegidos; nenhum excluído.')
for n in version-functional:
    expected=old[n].replace(b'0.9.9',b'0.10.0')
    if n.endswith('main_menu.gd'):expected=expected.replace(b'Etapa 10.9 \xe2\x80\xa2 F11',b'Etapa 10.10 \xe2\x80\xa2 F11')
    assert now[n]==expected,n
r=read('scripts/core/scene_router.gd')
assert 'path not in [HALLWAY, LIVING_KITCHEN]' in r and 'ResourceLoader.load_threaded_request(path, "PackedScene", false)' in r
poll=r.split('func _poll_prepared()')[1].split('func is_preparing')[0]
assert poll.index('THREAD_LOAD_LOADED')<poll.index('load_threaded_get(path)')
assert 'THREAD_LOAD_IN_PROGRESS' in poll and 'continue' in poll and 'preparing.erase(path)' in poll
assert 'change_scene_to_packed' in r and 'change_scene_to_file' in r
assert 'open(OPENING)' in r and 'GameState.reset_session()' in r
s=read('scripts/interaction/house_area.gd').split('func _switch_area')[1].split('func _back')[0]
assert 'fade_to_black' not in s and 'set_black_instant' not in s
order=['_lock()','SceneRouter.prepare(path)','while SceneRouter.is_preparing(path)','while get_tree().paused','GameState.set_flag(flag)','SceneRouter.open(path)','GameState.set_flag(flag, false)','_unlock()']
assert [s.index(x) for x in order]==sorted(s.index(x) for x in order)
for n,flag,dest in [('scripts/interaction/hallway_preview.gd','returning_upstairs','LIVING_KITCHEN'),('scripts/interaction/living_kitchen.gd','entering_downstairs','HALLWAY')]:
    t=read(n);ready=t.split('func _ready()')[1].split('\nfunc ')[0]
    assert 'SceneRouter.prepare(SceneRouter.'+dest+')' in ready
    assert ready.index('SaveSystem.restore_position')<ready.index('SaveSystem.request_checkpoint')
    branch=ready.split('GameState.has_flag("'+flag+'")')[1]
    assert 'fade_to_black' not in branch and 'set_black_instant' not in branch and 'camera.snap_to_target()' in branch
    if 'living_kitchen' in n:
        assert t.split('func _depart_for_school()')[1]==old[n].decode().split('func _depart_for_school()')[1]
    else:
        assert t.split('func _arrive()')[1]==old[n].decode().split('func _arrive()')[1]
print('2 rotas de escada verificadas: pré-carga, espera pausável, troca sem fade, recuperação de erro; portas e checkpoints preservados.')
# The actual vertex-baking loops must remain byte-identical apart from indentation.
for n,marker in [('scripts/player/dawn_skeletal_rig.gd','for s in range(original.get_surface_count()):'),('scripts/player/family_skeletal_model.gd','for surface in range(original.get_surface_count()):')]:
    t=read(n);o=old[n].decode()
    body=o[o.index('\t'+marker):o.index('\tvar instance := MeshInstance3D.new()',o.index(marker))]
    after=t[t.index('\t\t'+marker):t.index('\t\tif baked_cache.size()',t.index(marker))]
    assert body==''.join(line[1:] if line.startswith('\t') else line for line in after.splitlines(True)),n
    assert 'static var baked_cache: Dictionary = {}' in t and 'baked_cache.get(cache_key) as ArrayMesh' in t
    assert 'instance.skin = skin' in t and 'instance.material_override = source.material_override' in t
    assert t[t.index('\tvar instance := MeshInstance3D.new()',t.index(marker)):]==o[o.index('\tvar instance := MeshInstance3D.new()',o.index(marker)):]
print('2 caches limitados: loops originais de vértices/pesos idênticos, instâncias, materiais e Skin individuais preservados.')
assert 'scene_changed.connect(_on_scene_changed)' in r and 'transition_frames >= 120' in r and 'Time.get_ticks_usec()' in r
refs=set();scene_count=0
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
    if n.endswith('.tscn'):
        scene_count+=1
        ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',read(n)))
        uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',read(n)))
        assert uses<=ids,(n,uses-ids)
print(f'{len(refs)} referências internas; {scene_count} tabelas de recursos de cena.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL',flush=True)
    if result.returncode:print(result.stderr[-700:],flush=True)
print('Godot não executada; FPS, tempo de quadro, GPU e comportamento visual exigem validação local.')
