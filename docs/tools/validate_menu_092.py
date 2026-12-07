"""Auditoria estática da etapa 10.2. Uso: python docs/tools/validate_menu_092.py BASE_091.zip."""
from pathlib import Path
import sys, zipfile, subprocess, re
from PIL import Image
root=Path(__file__).resolve().parents[2]
base=Path(sys.argv[1]).resolve()
with zipfile.ZipFile(base) as z:
 assert z.testzip() is None
 old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not set(p.parts)&{'.godot','__pycache__'}}
changed={n for n in old if now[n]!=old[n]}
assert old.keys()<=now.keys()
version={'project.godot','scripts/interaction/house_area.gd','scripts/player/family_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/breakfast_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/jun_model_preview.gd','scenes/chapter_01/house_complete.tscn'}
assert changed==version|{'README.md','scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'},changed
for n in version: assert now[n]==old[n].replace(b'0.9.1',b'0.9.2'),n
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/','scenes/cinematics/','scenes/characters/'))]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; {len(set(now)-set(old))} novos; zero excluídos. {len(protected)} recursos protegidos idênticos.',flush=True)
menu=now['scripts/menus/main_menu.gd'].decode(); scene=now['scenes/menus/main_menu.tscn'].decode(); theme=now['assets/ui/dawn_theme.tres'].decode()
ids={'main','labs','saves','settings','graphics','audio','accessibility','credits','new','exit'}
actual=set(re.findall(r'_page\("(\w+)"\)',menu))|set(re.findall(r'_info_page\("(\w+)"',menu))
assert actual==ids,(actual,ids)
links=re.findall(r'_link\([^\n]*, "(\w+)"\)',menu)
assert set(links)<=ids
assert all(x in menu for x in ['SceneRouter.start_new_game()','KEY_ESCAPE','focus_previous','focus_next','focus_neighbor_top','focus_neighbor_bottom','_register_focus("new", cancel_new)','_register_focus("exit", cancel_exit)','FADE_SECONDS := 0.20','get_tree().quit()','Callable(), true','current_page not in ["main", "labs"]'])
for route in ['TECHNICAL_ROOM','MODEL_PREVIEW','FAMILY_PREVIEW','BREAKFAST_PREVIEW','SUMMER_PREVIEW','JUN_PREVIEW','CREATURE_PREVIEW']:
 assert 'SceneRouter.'+route in menu
for key in ['KEY_F2','KEY_F3','KEY_F4','KEY_F6','KEY_F7']: assert key in menu
assert 'FileAccess' not in menu and 'ConfigFile' not in menu and 'GameState.' not in menu
assert 'theme = ExtResource("2")' in scene and 'mouse_filter = 2' in scene
assert all('Button/styles/'+s in theme for s in ['normal','hover','pressed','disabled','focus'])
with Image.open(root/'assets/ui/menu_night.png') as im:
 assert im.size==(1920,1080); im.verify()
print(f'{len(ids)} telas; {len(links)} ligações explícitas; 7 rotas de laboratório e 5 atalhos; tema e fundo 1920x1080 verificados.',flush=True)
# Contraste WCAG de texto vs fundo (paleta, não captura da tela).
def lum(h):
 a=[int(h[i:i+2],16)/255 for i in (0,2,4)];return sum(w*(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4) for w,v in zip([.2126,.7152,.0722],a))
for fg,bg in [('f5f0fa','292237'),('f5f0fa','604a79'),('c9bddb','181322'),('f0d5a2','181322')]:
 ratio=(lum(fg)+.05)/(lum(bg)+.05);assert ratio>=4.5; print(f'Contraste de paleta #{fg}/#{bg}: {ratio:.2f}:1')
subprocess.run([sys.executable,str(root/'docs/tools/validate_integration_090.py'),str(base)],cwd=root,check=True)
print('Auditoria 10.2 concluída. Não executa a Godot; validação de interação, foco, layout e FPS depende do motor.')
