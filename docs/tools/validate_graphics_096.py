"""Auditoria estática e modelo lógico independente. Uso: python docs/tools/validate_graphics_096.py base.zip"""
import itertools, re, sys, zipfile, subprocess, os
from pathlib import Path
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
changed={n for n in old if old[n]!=now[n]}
allowed={'README.md','project.godot','scripts/core/window_display.gd','scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd','scripts/player/family_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/breakfast_preview.gd','scenes/chapter_01/house_complete.tscn'}
assert old.keys()<=now.keys() and changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/','scripts/dialogue/','scripts/interaction/')) or n in ('scripts/core/game_state.gd','scripts/core/scene_router.gd','scripts/ui/bedroom_hud.gd','scripts/player/bedroom_prototype.gd')]
assert all(old[n]==now[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} alterados; {len(protected)} protegidos; 0 excluídos.')
read=lambda n:now[n].decode()
core=read('scripts/core/window_display.gd'); ui=read('scripts/ui/graphics_settings.gd')
assert 'const SECONDS := 15.0' in core and 'Time.get_ticks_msec()' in core and 'if pending and remaining() == 0:' in core
assert core.count('cfg.save(PATH)')==1 and 'func keep_preview()' in core and 'confirmed = active.duplicate()' in core
assert 'func revert_preview' in core and '_restore_window(previous_window)' in core
assert 'window.scaling_3d_scale' in core and 'window.msaa_3d' in core and 'directional_shadow_atlas_set_size' in core and 'Engine.max_fps' in core and 'window_set_vsync_mode' in core
assert 'KEY_F11' in core and 'if embedded():' in core and 'window_get_size()' in core
for path in ['scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd']:
    assert 'res://scripts/ui/graphics_settings.gd' in read(path) and 'graphics_panel.enter()' in read(path)
assert 'revert_button.grab_focus()' in ui and 'func _exit_tree()' in ui and 'func _unhandled_key_input' in ui
sizes=[(960,540),(1280,720),(1600,900),(1920,1080),(2560,1440),(3840,2160)]
count=0
for monitor,req in itertools.product([(1024,768),(1280,680),(1366,728),(1920,1040),(2560,1400),(3840,2120),(800,500)],sizes):
    avail=(monitor[0]-24,monitor[1]-72)
    fits=[s for s in sizes if s[0]<=avail[0] and s[1]<=avail[1]]
    if not fits:
        w=max(320,min(avail[0],int(avail[1]*16/9)));fits=[(w,max(180,int(w*9/16)))]
    sel=req if req in fits else next((s for s in reversed(fits) if s[0]<=req[0] and s[1]<=req[1]),fits[0])
    assert sel in fits and sel[0]<=avail[0] and sel[1]<=avail[1]
    count+=1
print(f'{count} combinações analíticas de área útil/resolução.')
count=0
for old_mode,new_mode,embedded,event,valid in itertools.product(range(3),range(3),[False,True],['keep','revert','timeout','escape','save_error'],[False,True]):
    before=(old_mode,2); proposed=(old_mode if embedded else new_mode,0)
    active=proposed; saved=before
    if event=='keep' and (valid or embedded): saved=active
    else: active=before
    assert active==saved
    if event!='keep':assert saved==before
    if embedded:assert active[0]==old_mode
    count+=1
print(f'{count} combinações do modelo de confirmação (não execução do motor).')
refs=set()
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref)
            refs.add(ref)
print(f'{len(refs)} referências internas resolvidas.')
print('Godot não executada. Teste local necessário.')
