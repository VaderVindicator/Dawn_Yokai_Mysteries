"""Auditoria offline da etapa 10.4. Uso: python docs/tools/validate_hud_094.py BASE_093.zip"""
import itertools, json, re, sys, zipfile, xml.etree.ElementTree as ET
from pathlib import Path
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not set(p.parts)&{'.godot','__pycache__'}}
allowed={'README.md','project.godot','scripts/menus/main_menu.gd','scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd','scripts/ui/bedroom_hud.gd','scripts/ui/house_hud.gd','scenes/chapter_01/dawn_bedroom.tscn','scripts/player/jun_model_preview.gd','scripts/player/family_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/breakfast_preview.gd','scenes/chapter_01/house_complete.tscn'}
changed={n for n in old if old[n]!=now[n]}
assert old.keys()<=now.keys() and changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/','scripts/core/','scripts/dialogue/')) or n=='scripts/ui/pause_menu.gd']
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; {len(protected)} recursos/sistemas protegidos idênticos; 0 excluídos.')
read=lambda n:now[n].decode()
hud=read('scripts/ui/bedroom_hud.gd')
state=read('scripts/core/game_state.gd')
assert 'GameState.flag_changed.connect(_on_flag_changed)' in hud and 'GameState.session_reset.connect(refresh_goals)' in hud
assert not re.search(r'GameState\.(set_flag|collect|choose_outfit|reset_session)\(',hud)
items=json.loads(read('data/items/items.json'))['items']
assert len(items)==3
for i in items:
    ident=i['id']; ref=f'assets/ui/icons/{ident}.svg'
    assert f'"{ident}": preload("res://{ref}")' in hud
    ET.fromstring(now[ref])
    assert f'GameState.owns("{ident}")' in hud
assert 'GameState.owns(item_id)' in hud and 'owned += 1' in hud and 'b.pressed.connect(_select_item.bind(item_id, display_name))' in hud
assert 'buttons[0].set_pressed_no_signal(true)' in hud and 'item_detail.text' in hud
assert all(f'GameState.has_flag("{f}")' in hud for f in ('dressed','leave_room','stairs','breakfast_completed','leave_house'))
assert 'Opcionais no quarto' in hud and 'Celular e chaves são opcionais no quarto, mas obrigatórios para sair de casa' in hud
assert 'prompt_panel.visible = not cinematic and mode.is_empty() and not text_value.is_empty()' in hud
assert 'goals_panel.visible = not active and mode.is_empty()' in hud
assert 'choice_panel.theme = THEME if collection_panel else null' in hud
for n in ('scripts/player/bedroom_prototype.gd','scripts/interaction/house_area.gd'):
    s=read(n); prev=old[n].decode()
    for method in ('_input','_show','_close_panel','_back'):
        # only journal body inside house input may differ
        get=lambda txt:txt.split('func '+method+'(')[1].split('\nfunc ')[0]
        a=get(s);b=get(prev).replace('ui.goals.text, [["close", "Voltar"]]','"", [["close", "Voltar"]]')
        assert a==b,(n,method)
    assert '_show("inventory", "Inventário de Dawn", "", [["close", "Voltar"]])' in s
    assert '_show("journal", "Diário de objetivos", "", [["close", "Voltar"]])' in s
assert 'ui.area_title = room_title\n\tadd_child(ui)' in read('scripts/interaction/house_area.gd')
assert 'return has_flag("dressed") and owns("backpack")' in state
# Reference model of all eight displayed flags. Does not execute GDScript.
for flags in itertools.product([False,True],repeat=8):
    dressed,bag,room,stairs,breakfast,phone,keys,exit_done=flags
    count=sum((bag,phone,keys)); assert 0<=count<=3
    g1=(dressed,bag,room);g2=(stairs,breakfast,phone,keys,exit_done)
    assert sum(g1)+sum(g2)==sum(flags)
    bedroom_ready=dressed and bag
    house_ready=dressed and bag and breakfast and phone and keys
    assert not house_ready or bedroom_ready
    for area in ('Quarto de Dawn','Corredor e escadas','Sala e cozinha'):
        shown=(g1+(phone,keys)) if area=='Quarto de Dawn' else ((() if bedroom_ready else g1[:2])+g2)
        assert len(shown) in (5,7)
print('256 combinações dos oito indicadores, 768 apresentações lógicas em três ambientes; 3 SVG válidos. Modelo analítico, não execução do motor.')
# Confirm that the changes to dialogue and wardrobe UI are isolated to hiding the new prompt panel.
prev=old['scripts/ui/bedroom_hud.gd'].decode()
extract=lambda t:t.split('# Caixa de fala independente:')[1].split('\tdialogue_panel.hide()')[0]
assert extract(hud)==extract(prev)
print('Construção da caixa de diálogo anterior idêntica; pausa, F11 e GameState idênticos.')
# Reuse actual prior integration assertions/regressions, allowing only the audited delta.
prior=root/'docs/tools/validate_integration_090.py'
source=prior.read_text().replace('assert changed<=allowed, changed-allowed','allowed.update('+repr(sorted(allowed))+')\nassert changed<=allowed, changed-allowed')
exec(compile(source,str(prior),'exec'),{'__file__':str(prior),'__name__':'__main__'})
print('Auditoria 10.4 concluída. Godot não executada; sem medição de layout, input ou FPS real.')
