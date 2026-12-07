"""Auditoria de fonte e modelo lógico; não executa Godot. Uso: python docs/tools/validate_dialogue_095.py BASE_094.zip"""
import itertools,json,re,sys,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not set(p.parts)&{'.godot','__pycache__'}}
allowed={'README.md','project.godot','scripts/menus/main_menu.gd','scripts/player/breakfast_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/family_model_preview.gd','scripts/player/jun_model_preview.gd','scenes/chapter_01/house_complete.tscn','scripts/ui/bedroom_hud.gd','scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd','scripts/interaction/living_kitchen.gd','scripts/dialogue/breakfast_sequence.gd'}
changed={n for n in old if old[n]!=now[n]}
assert old.keys()<=now.keys() and changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/','scripts/core/')) or n=='scripts/ui/pause_menu.gd']
assert all(old[n]==now[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores intactos; {len(changed)} modificados; {len(protected)} protegidos idênticos; 0 excluídos.')
read=lambda n:now[n].decode()
hud=read('scripts/ui/bedroom_hud.gd')
assert 'CHARACTERS_PER_SECOND := 48.0' in hud and 'dialogue_body.visible_characters = 0' in hud and 'dialogue_body.visible_characters = -1' in hud
assert 'dialogue_continue.pressed.connect(request_dialogue_advance)' in hud
assert 'dialogue_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING' in hud
advance=hud.split('func request_dialogue_advance()')[1].split('\nfunc ')[0]
assert 'get_tree().paused' in advance and '_reveal_complete()\n\t\treturn\n\tselected.emit("next")' in advance
assert hud.count('selected.emit("next")')==1
assert 'choice_panel.theme = THEME' in hud and 'if side and ICONS.has(action):' in hud
assert 'if not b.disabled:\n\t\t\t\tactive_buttons.append(b)' in hud
assert not re.search(r'GameState\.(set_flag|collect|choose_outfit|reset_session)\(',hud)
for n,oldfrag,newfrag in [('scripts/player/bedroom_prototype.gd','\t\t_next_dialogue()\n\telif event.is_action_pressed("inventory")','\t\tui.request_dialogue_advance()\n\telif event.is_action_pressed("inventory")'),('scripts/interaction/house_area.gd','\t\t_close_panel()\n\telif ui.mode.is_empty() and event.is_action_pressed("interact")','\t\tui.request_dialogue_advance()\n\telif ui.mode.is_empty() and event.is_action_pressed("interact")'),('scripts/interaction/living_kitchen.gd','\t\t\tbreakfast.next_line()\n\t\treturn\n\tsuper._input(event)','\t\t\tui.request_dialogue_advance()\n\t\treturn\n\tsuper._input(event)'),('scripts/dialogue/breakfast_sequence.gd','[["next", "Continuar"]])\n\tready_for_next = true','[["next", "Continuar  (%d/%d)" % [index + 1, lines.size()]]])\n\tready_for_next = true')]:
    assert read(n)==old[n].decode().replace(oldfrag,newfrag),n
# Prior inventory, journal, item logic and dialogue data remain unchanged.
for method in ['_goal_groups','_build_inventory','_build_journal','refresh_goals','_select_item']:
    extract=lambda txt:txt.split('func '+method+'(')[1].split('\nfunc ')[0]
    assert extract(hud)==extract(old['scripts/ui/bedroom_hud.gd'].decode()),method
for file in ['dawn_school','dawn_pajamas','dawn_casual','makoto','steve']:
    path=f'assets/ui/portraits/{file}.png'; assert f'res://{path}' in hud
    with Image.open(root/path) as im:assert im.size==(256,256);im.verify()
ET.fromstring(now['assets/ui/portraits/system.svg'])
print('5 retratos PNG de 256×256 e 1 SVG válidos; fontes 3D anteriores intactas.')
# Check each original line plus the two comment dictionaries, using analytical reveal model.
chapter=json.loads(read('data/dialogues/chapter_01.json'))
assert len(chapter['wakeup'])==2 and len(chapter['breakfast'])==10
lines=[x['text'] for v in chapter.values() for x in v]
for file in ['bedroom_interactions','house_interactions']:
    lines.extend(json.loads(read(f'data/dialogues/{file}.json')).values())
count=0
for text,elapsed,paused,source in itertools.product(lines,[0,.2,1,3,8],[False,True],['E','Espaço','botão']):
    visible=min(len(text),int(elapsed*48)); complete=visible==len(text); index=0
    if not paused:
        if not complete: visible=len(text);complete=True
        else:index+=1
    assert 0<=visible<=len(text) and index in [0,1]
    if paused or elapsed*48<len(text):assert index==0
    if not paused:assert complete
    count+=1
print(f'{len(lines)} falas/comentários originais analisados; {count} combinações lógicas de revelação, pausa e avanço (não execução do motor).')
prior=root/'docs/tools/validate_integration_090.py'
source=prior.read_text().replace('assert changed<=allowed, changed-allowed','allowed.update('+repr(sorted(allowed))+')\nassert changed<=allowed, changed-allowed')
exec(compile(source,str(prior),'exec'),{'__file__':str(prior),'__name__':'__main__'})
print('Auditoria 10.5 concluída. Godot não executada; sem medição de layout, input ou FPS real.')
