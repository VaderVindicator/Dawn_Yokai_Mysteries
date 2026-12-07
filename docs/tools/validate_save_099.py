"""Auditoria estática e modelo independente. Não executa GDScript/Godot.
Uso: python docs/tools/validate_save_099.py <zip_098>
"""
from pathlib import Path
import hashlib, itertools, json, math, os, re, subprocess, sys, tempfile, zipfile
root = Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old = {n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now = {p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
changed = {n for n in old if now.get(n) != old[n]}
assert old.keys() <= now.keys()
allowed = {'README.md','project.godot','scenes/chapter_01/house_complete.tscn','scripts/core/game_state.gd','scripts/dialogue/breakfast_sequence.gd','scripts/interaction/hallway_preview.gd','scripts/interaction/house_area.gd','scripts/interaction/living_kitchen.gd','scripts/menus/main_menu.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/family_model_preview.gd','scripts/player/jun_model_preview.gd','scripts/ui/house_complete.gd','scripts/ui/pause_menu.gd'}
assert changed == allowed,(changed-allowed,allowed-changed)
protected = [n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/')) or n in ('scripts/core/window_display.gd','scripts/core/audio_settings.gd','scripts/core/access_settings.gd','scripts/ui/graphics_settings.gd','scripts/ui/audio_settings_panel.gd','scripts/ui/access_settings_panel.gd','scripts/ui/bedroom_hud.gd','scripts/core/scene_router.gd','scripts/dialogue/wakeup_sequence.gd','scripts/dialogue/steve_departure.gd','scripts/interaction/animated_door.gd','scripts/player/player_controller.gd','default_bus_layout.tres')]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} alterados; {len(protected)} protegidos; 0 excluídos.')
read=lambda n:now[n].decode()
code=read('scripts/core/save_system.gd')
flags=json.loads(re.search(r'const FLAGS := (\[.*\])',code).group(1))
assert len(flags)==12 and len(set(flags))==12
assert not set(flags)&{'returning_bedroom','entering_hallway','entering_downstairs','returning_upstairs'}
assert 'SaveSystem="*res://scripts/core/save_system.gd"' in read('project.godot')
for n in ['scripts/player/bedroom_prototype.gd','scripts/interaction/hallway_preview.gd','scripts/interaction/living_kitchen.gd']:
    t=read(n); assert 'if SaveSystem.restore_position(self, player, camera):\n\t\treturn\n\tSaveSystem.request_checkpoint(self)' in t
for n in ['scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd']:
    t=read(n).split('func save_ready()')[1]; assert all(x in t for x in ['ui.mode.is_empty()', 'player.input_enabled','player.is_physics_processing()', 'player.is_on_floor()'])
assert 'not is_instance_valid(intro)' in read('scripts/player/bedroom_prototype.gd')
assert 'SaveSystem.request_checkpoint(area)' in read('scripts/dialogue/breakfast_sequence.gd')
assert 'SaveSystem.finish_scene(self)' in read('scripts/ui/house_complete.gd')
assert 'GameState.flags = data["flags"].duplicate(true)' in code and 'tree.paused = was_paused' in code
assert 'SaveSystem.latest_slot()' in read('scripts/menus/main_menu.gd')
assert 'SaveSystem.occupied(slot)' in read('scripts/ui/pause_menu.gd')
assert 'focus_index = 1' in read('scripts/ui/pause_menu.gd')
# Existing story/controller functions remain exact except the new insertion points.
for n in ['scripts/dialogue/breakfast_sequence.gd','scripts/interaction/living_kitchen.gd','scripts/interaction/hallway_preview.gd','scripts/player/bedroom_prototype.gd']:
    t=read(n).replace('\tif SaveSystem.restore_position(self, player, camera):\n\t\treturn\n\tSaveSystem.request_checkpoint(self)\n','').replace('\tSaveSystem.request_checkpoint(area)\n','')
    if 'func save_ready()' in t:t=t.split('\nfunc save_ready()')[0]
    assert t.rstrip()==old[n].decode().rstrip(),n
# Independent model of serialized state, all flag combinations, outfits and 4 locations.
scenes=['bedroom','hallway','living_kitchen','house_complete']
outfits=['pajamas','school_navy','school_cardigan','casual']
def valid(f,o,s):
    if not f['opening_resolved'] or not f['wakeup_seen'] or f['dressed']!=(o in outfits[1:3]):return False
    if f['steve_departed']!=f['breakfast_completed'] or (f['stairs'] and not f['leave_room']) or (f['breakfast_completed'] and not f['stairs']) or (f['leave_room'] and not f['backpack_collected']):return False
    if s!='bedroom' and not f['leave_room']:return False
    if s in scenes[2:] and not f['stairs']:return False
    if f['leave_house']!=(s==scenes[3]):return False
    return not f['leave_house'] or all(f[k] for k in ['dressed','backpack_collected','breakfast_completed','phone_collected','keys_collected'])
count=accepted=0
for bits,o,s in itertools.product(itertools.product([False,True],repeat=len(flags)),outfits,scenes):
    f=dict(zip(flags,bits));count+=1
    if not valid(f,o,s):continue
    accepted+=1
    data={'schema':1,'revision':1,'chapter':'chapter_01','scene':s,'outfit':o,'flags':f,'position':[0,0,0],'yaw':0,'seconds':123,'date':'2026-12-05 12:34:56'}
    assert json.loads(json.dumps(data))==data
    assert f['wakeup_seen'] and f['steve_departed']==f['breakfast_completed']
    if s==scenes[3]:assert all(f[k] for k in ['leave_house','phone_collected','keys_collected','breakfast_completed'])
print(f'{count} combinações de flags/roupa/local; {accepted} estados consistentes serializados no modelo Python.')
# Envelope/checksum and backup behavior modeled using real files in a temp directory.
def encode(data):
    payload=json.dumps(data,sort_keys=True,ensure_ascii=False)
    return json.dumps({'payload':payload,'sha256':hashlib.sha256(payload.encode()).hexdigest()})
def decode(path):
    try:
        v=json.loads(path.read_text());p=v['payload']
        if hashlib.sha256(p.encode()).hexdigest()!=v['sha256']:return None
        x=json.loads(p);return x if x['schema']==1 else None
    except (OSError,ValueError,KeyError,TypeError):return None
with tempfile.TemporaryDirectory() as d:
    p=Path(d)/'slot_01.json';b=Path(str(p)+'.bak');tmp=Path(str(p)+'.tmp')
    first={'schema':1,'revision':1};second={'schema':1,'revision':2}
    assert decode(p) is None
    p.write_text(encode(first));assert decode(p)==first
    tmp.write_text(encode(second));assert decode(tmp)==second
    p.rename(b);assert (decode(p) or decode(b))==first
    tmp.rename(p);assert decode(p)==second and decode(b)==first
    p.write_text('{');assert (decode(p) or decode(b))==first
    p.write_text(encode({'schema':2,'revision':3}));assert (decode(p) or decode(b))==first
    env=json.loads(encode(second));env['payload']=env['payload'].replace('2','9');p.write_text(json.dumps(env));assert (decode(p) or decode(b))==first
    b.write_text('');assert (decode(p) or decode(b)) is None
print('8 verificações de envelope/backup em arquivos temporários (modelo Python).')
refs=set();scenes_count=0
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
    if n.endswith('.tscn'):
        scenes_count+=1
        ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',read(n)))
        uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',read(n)))
        assert uses<=ids,(n,uses-ids)
print(f'{len(refs)} referências internas; {scenes_count} tabelas de recursos de cena.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL')
    if result.returncode: print(result.stderr[-800:])
print('Godot não executada. Modelo independente não substitui os testes de execução.')
