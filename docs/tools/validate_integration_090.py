"""Auditoria de fonte, PCM e modelo lógico de rotas; não executa GDScript."""
from pathlib import Path
import itertools, json, re, sys, zipfile, wave, subprocess
import numpy as np
root=Path(__file__).resolve().parents[2]
read=lambda p:(root/p).read_text()
preview=read('scripts/cinematics/summer_preview.gd')
router=read('scripts/core/scene_router.gd')
menu=read('scripts/menus/main_menu.gd')
complete=read('scripts/ui/house_complete.gd')
room=read('scripts/player/bedroom_prototype.gd')
wake=read('scripts/dialogue/wakeup_sequence.gd')
assert '@export var story_mode: bool = false' in preview
assert 'story_mode = true' in read('scenes/cinematics/opening_story.tscn')
assert 'summer_preview.tscn' in read('scenes/cinematics/opening_story.tscn')
assert 'SceneRouter.start_new_game()' in menu and 'SceneRouter.start_new_game() if restart' in complete
assert 'SceneRouter.open(SceneRouter.SUMMER_PREVIEW)' in menu
assert 'var result := open(OPENING)\n\tif result == OK:\n\t\tGameState.reset_session()' in router
assert 'if story_mode and elapsed >= DURATION:\n\t\t_finish_story(false)' in preview
assert 'if story_mode:\n\t\t_finish_story(elapsed < DURATION)\n\telse:\n\t\t_return_menu()' in preview
assert 'resume_after_dialog = playing' in preview and 'playing = resume_after_dialog and elapsed < DURATION' in preview
assert 'if leaving or loading:\n\t\treturn' in preview
assert preview.count('GameState.set_flag(')==2
finish=preview.split('func _finish_story(')[1].split('\nfunc ')[0]
assert finish.index('audio.stop()')<finish.index('SceneRouter.open(SceneRouter.BEDROOM)')<finish.index('if result == OK:')<finish.index('GameState.set_flag("opening_resolved")')
assert 'GameState.set_flag("opening_skipped", skipped)' in finish
assert 'if GameState.has_flag("returning_bedroom"):' in room and 'elif not GameState.has_flag("wakeup_seen"):' in room
assert 'var after_opening := GameState.has_flag("opening_resolved")' in room and 'await intro.enter(player, passage, spawn.global_position, after_opening)' in room
assert '_set_eyes_closed(not after_opening)' in wake and 'if after_opening:\n\t\tawait passage.fade_to_black(false)' in wake
assert 'GameState.set_flag("wakeup_seen")' in room
assert 'Color(0.045, 0.035, 0.055, 1.0)' in preview and 'Color(0.045, 0.035, 0.055, 0.0)' in read('scripts/interaction/animated_door.gd')
assert 'sleeper.global_position = Vector3(0.13, 1.02, -1.53)' in wake
assert 'const SLEEP_PELVIS := Vector3(0.13, 1.02, -2.07)' in read('scripts/cinematics/wakeup_montage.gd')
assert np.allclose(np.array([.13,1.02,-2.07])-np.array([0,0,-.54]),[.13,1.02,-1.53])
assert 'wakeup_montage_089.wav' in preview
# Reference-state matrix: exercise expected route on completion/skip/cancel and failure;
# source assertions above bind it to implementation decisions; no claim of engine tests.
count=0
for story,event,prior_play,route_ok in itertools.product([False,True],['finish','skip','cancel'],[False,True],[False,True]):
    dest=None;flags={};playing=False
    if event=='cancel':playing=prior_play
    elif event=='skip' or story:
        if route_ok:
            dest='bedroom' if story else 'menu'
            if story: flags={'opening_resolved':True,'opening_skipped':event=='skip'}
    if not story:assert not flags and dest!='bedroom'
    if event=='cancel':assert dest is None and playing==prior_play and not flags
    if story and event in ['finish','skip'] and route_ok:assert flags['opening_resolved'] and dest=='bedroom' and flags['opening_skipped']==(event=='skip')
    if not route_ok:assert not flags and dest is None
    count+=1
print(f'{count} combinações do modelo lógico de rotas (não execução da Godot).')
starts=[float(x) for x in re.search(r'const SHOT_STARTS := \[([^]]+)\]',preview)[1].split(',')]
assert starts==[0,5,10,14,20,25,31,38,43,50,56,60] and 'const DURATION := 66.0' in preview
for frame in range(3961):
 t=frame/60;shot=max(i for i,s in enumerate(starts) if s<=t)
 assert 0<=t-starts[shot]<=([*starts[1:],66][shot]-starts[shot])+1e-9
print('3961 instantes nos 12 planos de 66 s, sem intervalos na linha do tempo.')
with wave.open(str(root/'assets/audio/cinematics/wakeup_montage_089.wav'),'rb') as w:
 assert w.getframerate()==44100 and w.getnframes()==66*44100 and w.getnchannels()==1 and w.getsampwidth()==2
 pcm=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype(float)/32768
 t=np.arange(len(pcm))/44100
 def sm(a,b):
  u=np.clip((t-a)/(b-a),0,1);return u*u*(3-2*u)
 db=-3-sm(40,43)+3*sm(49,50.5)-2*sm(59.5,60.3)+2*sm(63.25,64)
 mixed=pcm*10**(db/20)
 assert np.isfinite(mixed).all() and np.max(np.abs(mixed))<1
 assert np.max(abs(np.diff(db)))<.001
 print(f'Ganho da história {min(db):.1f} a {max(db):.1f} dB; pico analítico {20*np.log10(np.max(abs(mixed))):.2f} dBFS, sem saturação digital.')
refs=set();scenes=0
for p in root.rglob('*'):
 if p.suffix=='.json':json.loads(p.read_text())
 if p.suffix not in {'.gd','.tscn','.godot','.gdshader','.tres'}:continue
 s=p.read_text()
 for ref in re.findall(r'res://[^"\s\)]+',s):
  if '%' not in ref and not ref.endswith('/'):
   assert (root/ref[6:]).is_file(),(p,ref)
   refs.add(ref)
 if p.suffix=='.tscn':
  scenes+=1
  ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',s)); uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',s));assert uses<=ids,(p,uses-ids)
with zipfile.ZipFile(sys.argv[1]) as z:
 assert z.testzip() is None
 old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and '__pycache__' not in p.parts and '.godot' not in p.parts}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
allowed={'project.godot','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn','scripts/player/family_model_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/breakfast_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/interaction/house_area.gd','scenes/chapter_01/house_complete.tscn','README.md','scenes/cinematics/README.md','scripts/cinematics/summer_preview.gd','scripts/cinematics/wakeup_montage.gd','scripts/core/scene_router.gd','scripts/ui/house_complete.gd','scripts/dialogue/wakeup_sequence.gd','docs/tools/validate_house_exit_077.py'}
assert changed<=allowed, changed-allowed
assert all(now[n]==old[n] for n in old if n.startswith(('assets/','data/','scenes/characters/')))
print(f'{len(refs)} referências de arquivos; {scenes} tabelas de recursos de cenas. {len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} alterados; 0 excluídos.')
for check in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
 subprocess.run([sys.executable,str(root/check)],cwd=root,check=True,stdout=subprocess.DEVNULL)
 print('PASS '+check,flush=True)
print('6/6 regressões offline; a checagem histórica da rota de reinício foi adaptada. Godot não executada; não mede renderização, FPS, uso de memória, sincronismo real nem tempo de carregamento.')
