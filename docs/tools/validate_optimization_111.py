"""Auditoria estática e modelo da grade. Não executa Godot; uso: python ... base.zip."""
from pathlib import Path
import re, sys, json, math, struct, subprocess, zipfile, os
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys()<=now.keys()
changed={n for n in old if now[n]!=old[n]}
protected=[n for n in old if n.startswith(('assets/','data/','scripts/ui/','scenes/')) and n!='scenes/chapter_01/house_complete.tscn' or n in ['default_bus_layout.tres','docs/house_layout.json','scripts/dialogue/steve_departure.gd','scripts/interaction/animated_door.gd','scripts/interaction/house_area.gd','scripts/interaction/hallway_preview.gd','scripts/core/game_state.gd','scripts/core/window_display.gd','scripts/core/audio_settings.gd','scripts/core/access_settings.gd','scripts/player/player_controller.gd','scripts/player/breakfast_pose.gd']]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; {len(now)-len(old)} acrescentados; {len(protected)} protegidos; 0 excluídos.')
# Verify original cinematic frame samplers, model geometry files, route selection, and save format.
def code(n, prior=False):return (old if prior else now)[n].decode()
for n, marker in [('summer_preview','func _apply_frame()'),('summer_montage','func _interior('),('romantic_montage','func _tree('),('nightmare_montage','func _frame('),('wakeup_montage','func _eyes(')]:
    path=f'scripts/cinematics/{n}.gd';a,b=code(path,True),code(path)
    if n=='summer_preview':
        assert a.split(marker,1)[1].split('func _finish_story',1)[0]==b.split(marker,1)[1].split('func _finish_story',1)[0]
    else:assert a.split(marker,1)[1]==b.split(marker,1)[1]
opening=code('scripts/cinematics/summer_preview.gd')
assert 'const DURATION := 66.0' in opening
assert re.search(r'const SHOT_STARTS[^\n]+',opening)[0]==re.search(r'const SHOT_STARTS[^\n]+',code('scripts/cinematics/summer_preview.gd',True))[0]
assert 'await _prepare_story()' in opening and 'await SceneRouter.wait_prepared(SceneRouter.BEDROOM)' in opening
assert opening.index('await _prepare_story()')<opening.index('loading = false',opening.index('await _prepare_story()'))<opening.index('\n\t_apply_frame()')<opening.index('\n\t_sync_audio()')
assert len(re.findall(r'await _prepare_step\(',opening))==10
print('21 passos de preparação (4+9+5+3); amostradores da cinemática e duração originais preservados.')
# Exact array expressions, preserving order/weight rounding. Check no shape formulas altered.
for f in ['dawn_skeletal_rig','family_skeletal_model','jun_model','creature_model']:
    n=f'scripts/player/{f}.gd';a,b=code(n,True),code(n)
    for array,typ in [('indices','Int32'),('weights','Float32')]:
        values=re.search(rf'{array}\.append_array\(Packed{typ}Array\(\[(.*?)\]\)\)',a)[1].split(', ')
        assert len(values)==4
        for i,value in enumerate(values):assert f'{array}[v * 4 + {i}] = {value}' in b,(n,array,i)
        assert f'{array}.resize(points.size() * 4)' in b
    if f=='family_skeletal_model':
        a=a.split('func _influence(',1)[1].split('func _sync_visibility',1)[0]
        b=b.split('func _influence(',1)[1].split('func _sync_visibility',1)[0]
        assert a[a.index('\tvar side:'):].replace('source.get_parent() == $Head','is_head')==b[b.index('\tvar side:'):]
    if f in ('jun_model','creature_model'):
        assert a.split('func _influence(',1)[1].split('\nfunc ',1)[0]==b.split('func _influence(',1)[1].split('\nfunc ',1)[0]
face='scripts/player/jun_face_rig.gd';assert code(face,True).split('func _target_vertex(',1)[1].split('func _morph(',1)[0]==code(face).split('func _target_vertex(',1)[1].split('func _morph(',1)[0]
print('4 rigs: 32 expressões de índices/pesos conferidas; fórmulas de influência e morph preservadas.')
# Model of grid using Godot-style float32 Vector2 coordinates and same threshold.
f32=lambda x:struct.unpack('f',struct.pack('f',x))[0]
layout=json.loads(now['docs/house_layout.json'])['living_kitchen']['collision_boxes']
boxes=[(c[0],c[2],s[0]*.5,s[2]*.5) for n,c,s,_ in layout if not n.startswith(('Floor','StairLanding')) and c[1]+s[1]*.5>=.1 and c[1]-s[1]*.5<=2.13]
def blocked(x,z,box):
    cx,cz,hx,hz=box
    dx=f32(max(0.,abs(f32(x/10)-cx)-hx));dz=f32(max(0.,abs(f32(z/10)-cz)-hz))
    return f32(math.sqrt(f32(f32(dx*dx)+f32(dz*dz))))<.6
cells={(x,z) for z in range(-44,45) for x in range(-64,65)}
old_solid=set();old_checks=0
for x,z in cells:
    for box in boxes:
        old_checks+=1
        if blocked(x,z,box):old_solid.add((x,z));break
new_solid=set();new_checks=0
for box in boxes:
    cx,cz,hx,hz=box
    for z in range(max(-44,math.floor((cz-hz-.6)*10)-1),min(44,math.ceil((cz+hz+.6)*10)+1)+1):
        for x in range(max(-64,math.floor((cx-hx-.6)*10)-1),min(64,math.ceil((cx+hx+.6)*10)+1)+1):
            new_checks+=1
            if blocked(x,z,box):new_solid.add((x,z))
assert old_solid==new_solid
route='scripts/dialogue/breakfast_sequence.gd';a,b=code(route,True),code(route)
assert a.split('\tvar from_id :=',1)[1].split('func _clear',1)[0]==b.split('\tvar from_id :=',1)[1].split('func _blocked_by_box',1)[0]
assert 'static var route_grid: AStarGrid2D' in b
print(f'Grade: {len(cells)} células iguais; {len(new_solid)} bloqueadas; {old_checks:,} → {new_checks:,} comparações de obstáculo ({100*(1-new_checks/old_checks):.2f}% a menos no modelo Python); busca seguinte reutiliza a grade. Compressão do caminho idêntica.')
# Check save format and all persistence methods are byte-identical (only call-site timing changed).
save='scripts/core/save_system.gd';assert code(save,True).split('func _snapshot(',1)[1]==code(save).split('func _snapshot(',1)[1]
probe='scripts/core/performance_probe.gd';a,b=code(probe,True),code(probe)
assert re.findall(r'store_csv_line\(PackedStringArray\(\["[^\n]+',a)==re.findall(r'store_csv_line\(PackedStringArray\(\["[^\n]+',b)
assert a.split('func _sample(',1)[1].split('func _finish(',1)[0]==b.split('func _sample(',1)[1].split('func _finish(',1)[0]
assert 'metadata["operations"] = operations' in b and 'MAX_OPERATIONS := 2048' in b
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
print(f'{len(refs)} referências internas; {scene_count} tabelas de recursos; formato dos saves, CSVs e estatísticas preservado.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL',flush=True)
    if result.returncode:print(result.stderr[-700:],flush=True)
print('Godot não executada; compilação, aparência, memória e tempos reais exigem validação local.')
