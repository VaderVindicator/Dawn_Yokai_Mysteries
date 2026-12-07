"""Auditoria estática, não executa Godot. Uso: python docs/tools/validate_pause_093.py BASE_092.zip"""
import sys, zipfile, re, itertools, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
base=Path(sys.argv[1]).resolve()
with zipfile.ZipFile(base) as z:
 assert z.testzip() is None
 old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not set(p.parts)&{'.godot','__pycache__'}}
assert old.keys()<=now.keys()
changed={n for n in old if now[n]!=old[n]}
allowed={'project.godot','README.md','scripts/menus/main_menu.gd','scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd','scripts/interaction/living_kitchen.gd','scripts/dialogue/wakeup_sequence.gd','scripts/dialogue/breakfast_sequence.gd','scripts/dialogue/steve_departure.gd','scenes/chapter_01/dawn_bedroom.tscn','scripts/player/family_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/breakfast_preview.gd','scripts/player/jun_model_preview.gd','scenes/chapter_01/house_complete.tscn'}
assert changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/'))]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; {len(set(now)-set(old))} novos; zero excluídos; {len(protected)} recursos protegidos idênticos.',flush=True)
read=lambda n:now[n].decode()
pause=read('scripts/ui/pause_menu.gd')
assert 'process_mode = Node.PROCESS_MODE_ALWAYS' in pause and 'layer = 110' in pause and 'Control.MOUSE_FILTER_STOP' in pause
assert 'get_tree().paused = true' in pause and 'get_tree().paused = false' in pause and 'previous_focus.grab_focus()' in pause
assert 'GameState.' not in '\n'.join(l for l in pause.splitlines() if not l.startswith('##'))
assert 'SceneRouter.open(SceneRouter.MAIN_MENU)' in pause and 'if result != OK:' in pause and 'tree.paused = true' in pause
assert all(x in pause for x in ['focus_previous','focus_next','focus_neighbor_top','focus_neighbor_bottom','focus_index = 1','Callable(), true','_exit_tree()'])
for n in ['scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd']:
 s=read(n);assert 'pause_menu.call("open_pause",' in s and 'add_child(pause_menu)' in s
 assert 'if event.is_action_pressed("ui_cancel"):' in s
 assert 'SceneRouter.open(SceneRouter.MAIN_MENU)' not in s
s=read('scripts/interaction/living_kitchen.gd');assert 'if event.is_action_pressed("ui_cancel"):\n\t\tsuper._input(event)' in s
count=0
for n in ['scripts/dialogue/breakfast_sequence.gd','scripts/dialogue/steve_departure.gd']:
 s=read(n)
 # Guarded continuations: every original frame wait is followed by pause gate.
 orig=old[n].decode();waits=orig.count('await get_tree().process_frame')
 assert s.count('while get_tree().paused:')==waits
 assert s.count('await get_tree().process_frame')==2*waits
 count+=waits
assert re.findall(r'create_timer\(([^)]+)\)',read('scripts/dialogue/wakeup_sequence.gd'))==['0.55, false','0.22, false']
print(f'{count} pontos de espera por quadro protegidos; 2 temporizadores pausáveis; 3 cenários residenciais ligados à pausa.',flush=True)
project=read('project.godot');window=read('scripts/core/window_display.gd')
assert 'WindowDisplay="*res://scripts/core/window_display.gd"' in project and 'window/stretch/aspect="keep"' in project
assert 'window/size/viewport_width=1920' in project and 'window/size/viewport_height=1080' in project
assert all(x in window for x in ['KEY_F11','Window.MODE_FULLSCREEN','Window.MODE_MAXIMIZED','Window.MODE_WINDOWED','window.mode = restore_mode','PROCESS_MODE_ALWAYS'])
# Fit calculations for common usable window sizes: not measurements of the user's desktop.
for w,h in [(1280,720),(1908,968),(1920,1080),(1366,768),(2560,1440),(1024,768)]:
 scale=min(w/1920,h/1080);cw,ch=1920*scale,1080*scale
 assert cw<=w+1e-6 and ch<=h+1e-6 and abs(cw/ch-16/9)<1e-9
 print(f'Área {w}x{h}: conteúdo teórico {cw:.1f}x{ch:.1f} (aspecto preservado).')
# Reference model: state invariants for pause/resume/settings/exit (not runtime).
checks=0
for area,phase,action in itertools.product(['quarto','corredor','sala'],['livre','diálogo','sequência'],['retomar','configurações','cancelar saída','confirmar saída']):
 session={'position':(1,2,3),'items':['phone'],'flags':{'breakfast_completed':False},'phase':phase}
 before=repr(session);paused=True;dest=area
 if action=='retomar':paused=False
 elif action=='confirmar saída':paused=False;dest='menu'
 assert repr(session)==before
 assert paused==(action in ['configurações','cancelar saída'])
 assert (dest=='menu')==(action=='confirmar saída')
 checks+=1
print(f'{checks} combinações do modelo lógico de pausa (não execução do motor).',flush=True)
# Reuse integration assertions and regressions, only extend its allowed changes in memory.
prior=root/'docs/tools/validate_integration_090.py'
source=prior.read_text().replace('assert changed<=allowed, changed-allowed','allowed.update('+repr(sorted(allowed))+')\nassert changed<=allowed, changed-allowed')
exec(compile(source,str(prior),'exec'),{'__file__':str(prior),'__name__':'__main__'})
print('Auditoria 10.3 concluída; não valida input, renderização, FPS ou pausa real na Godot.')
