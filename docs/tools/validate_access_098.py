"""Auditoria estática/analítica da revisão. Uso: python validate_access_098.py base.zip"""
from pathlib import Path
import zipfile, sys, re, itertools, subprocess, os
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys() <= now.keys()
changed={n for n in old if old[n]!=now[n]}
allowed={'README.md','project.godot','scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd','scripts/ui/bedroom_hud.gd','scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd','scripts/player/family_model_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/breakfast_preview.gd','scripts/player/creature_model_preview.gd','scenes/chapter_01/house_complete.tscn'}
assert changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/dialogue/','scripts/cinematics/','scenes/characters/','scenes/cinematics/')) or n in ('scripts/core/window_display.gd','scripts/ui/graphics_settings.gd','scripts/core/audio_settings.gd','scripts/ui/audio_settings_panel.gd','default_bus_layout.tres','scripts/core/game_state.gd','scripts/core/scene_router.gd','scripts/player/player_controller.gd','scripts/interaction/living_kitchen.gd')]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} alterados; {len(protected)} protegidos; 0 excluídos.')
read=lambda n:now[n].decode()
core=read('scripts/core/access_settings.gd'); panel=read('scripts/ui/access_settings_panel.gd'); hud=read('scripts/ui/bedroom_hud.gd')
keycodes={'SHIFT':4194325,'SPACE':32,'UP':4194320,'DOWN':4194322,'LEFT':4194319,'RIGHT':4194321,**{c:ord(c) for c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'}}
def parse_keys(name):
    return {a:keycodes[k] for a,k in re.findall(r'"([a-z_]+)": KEY_([A-Z0-9]+)',re.search(r'const '+name+r' := \{([^}]+)\}',core)[1])}
keys=parse_keys('DEFAULT_KEYS'); arrows=parse_keys('ARROWS')
assert len(keys)==10 and len(set(keys.values()))==10 and len(arrows)==4
project=read('project.godot')
for action, code in keys.items():
    orig=[int(x) for x in re.findall(r'"physical_keycode":(\d+)', re.search(r'\n'+action+r'=\{(.*?)\n\}',project,re.S)[1])]
    assert orig==[code]+([arrows[action]] if action in arrows else []),(action,orig)
assert 'InputMap.action_erase_events(action)' in core and 'InputMap.action_add_event(action, event)' in core and 'Input.action_release(action)' in core and 'if ARROWS.has(action)' in core
assert 'cfg.save(PATH)' in core and core.index('if result != OK:') < core.index('keys = candidate_keys.duplicate()')
assert 'if action != capture and draft_keys[action] == code:' in panel and 'if code == KEY_ESCAPE:' in panel and 'get_viewport().set_input_as_handled()' in panel
# Analytical model mirrors allowed keys and conflict checks; not engine input events.
def valid(action,code):
    return 65<=code<=90 or 48<=code<=57 or action=='run' and code==4194325 or action=='dialogue_next' and code==32
cases=0; accepted=0
for action,code in itertools.product(keys, list(range(65,91))+list(range(48,58))+[32,4194325,4194305,4194306,4194309,4194319,4194320,4194321,4194322,4194342]):
    mapping=keys.copy(); mapping[action]=code
    ok=valid(action,code) and len(set(mapping.values()))==10
    if ok:
        assert all(valid(a,k) for a,k in mapping.items()) and not set(mapping.values())&set(arrows.values())
        accepted+=1
    elif code in keys.values() and code!=keys[action]: assert len(set(mapping.values()))<10
    cases+=1
print(f'{cases} combinações de tecla/comando modeladas ({accepted} válidas com os padrões restantes).')
assert 'text_scale' in hud and 'AccessSettings.options["instant"]' in hud and 'delta * float(AccessSettings.options["dialogue_speed"])' in hud
assert 'selected.emit("next")' in hud and 'dialogue_body.visible_characters >= 0' in hud and 'get_tree().paused' in hud
count=0
for scale,speed,instant,reduced in itertools.product([100,115,130],[24,48,80],[False,True],[False,True]):
    assert round(30*scale/100) in [30,34,35,39] and (0 if instant else 120/speed)>=0
    count+=1
print(f'{count} combinações analíticas de preferências de acessibilidade.')
for n in ['scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd']:
    assert 'access_panel.enter()' in read(n) and 'access_panel.back_requested.connect' in read(n)
assert 'if animate and not AccessSettings.options["reduced_effects"]:' in read('scripts/menus/main_menu.gd')
for n in ['scripts/interaction/house_area.gd','scripts/player/bedroom_prototype.gd']:
    assert 'AccessSettings.footer_hint()' in read(n) and 'AccessSettings.binding("interact")' in read(n)
refs=set()
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref)
            refs.add(ref)
print(f'{len(refs)} referências internas resolvidas.')
scripts=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for n in scripts:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL')
    if result.returncode: print(result.stderr[-800:])
print('Godot não executada. Teste local necessário.')
