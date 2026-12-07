"""Uso: python docs/tools/validate_stage_099.py caminho/versao_0.9.0.zip"""
from pathlib import Path
import sys, zipfile, subprocess, hashlib
root=Path(__file__).resolve().parents[2]
base=Path(sys.argv[1]).resolve()
version={'project.godot','scripts/interaction/house_area.gd','scripts/player/family_model_preview.gd','scripts/player/creature_model_preview.gd','scripts/player/breakfast_preview.gd','scripts/player/bedroom_prototype.gd','scripts/player/jun_model_preview.gd','scripts/menus/main_menu.gd','scenes/chapter_01/house_complete.tscn','scenes/menus/main_menu.tscn'}
docs={'README.md','scenes/cinematics/README.md'}
added={'docs/tools/validate_stage_099.py','documentation/ACEITACAO_099.md','documentation/VALIDACAO_091.txt'}
with zipfile.ZipFile(base) as z:
 assert z.testzip() is None
 old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not set(p.parts)&{'.godot','__pycache__'}}
assert old.keys()<=now.keys()
assert set(now)-set(old)==added
changed={n for n in old if old[n]!=now[n]}
assert changed==version|docs,changed
for n in version:
 expected=old[n].replace(b'0.9.0',b'0.9.1')
 if n in {'scripts/menus/main_menu.gd','scenes/menus/main_menu.tscn'}: expected=expected.replace(b'Etapa 9.8',b'Etapa 9.9')
 assert now[n]==expected,n
for n in docs: assert now[n].endswith(old[n]),n
protected=[n for n in old if n.startswith(('assets/','data/','scripts/cinematics/')) or (n.startswith('scenes/cinematics/') and n.endswith('.tscn'))]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores identicos; {len(changed)} modificados (10 etiquetas e 2 documentos); {len(added)} novos; nenhum excluido.',flush=True)
print(f'{len(protected)} arquivos protegidos de recursos, dados e cinematica identicos; SHA256 WAV: '+hashlib.sha256(now['assets/audio/cinematics/wakeup_montage_089.wav']).hexdigest(),flush=True)
subprocess.run([sys.executable,str(root/'docs/tools/validate_integration_090.py'),str(base)],cwd=root,check=True)
print('Consolidacao estatica aprovada; nenhuma mudanca funcional. Nao e teste de execucao da Godot.')
