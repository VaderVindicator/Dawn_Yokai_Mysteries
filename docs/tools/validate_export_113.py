"""Auditoria estática de exportação, não substitui a exportação Godot real.
Uso: python docs/tools/validate_export_113.py /caminho/0.11.2.zip
"""
from pathlib import Path
import configparser, fnmatch, re, subprocess, sys, zipfile, os, struct, json
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys() <= now.keys()
changed={n for n in old if old[n]!=now[n]}
allowed={'project.godot','README.md','scripts/core/scene_router.gd','scripts/core/performance_probe.gd','scripts/menus/main_menu.gd','scenes/chapter_01/house_complete.tscn',*(f'scripts/player/{name}_preview.gd' for name in ['dawn_model','family_model','breakfast','jun_model','creature_model'] if name!='dawn_model')}
assert changed==allowed,(changed-allowed,allowed-changed)
print(f'{len(old)-len(changed)}/{len(old)} arquivos-base idênticos, {len(changed)} modificados; nenhum excluído.')
read=lambda n:now[n].decode()
protected=[n for n in old if n.startswith(('assets/','data/','scenes/','scripts/')) and n not in allowed]
assert all(old[n]==now[n] for n in protected)
print(f'{len(protected)} recursos/scripts de jogo protegidos idênticos.')
# Identity and save compatibility; only three specific project lines changed.
p=read('project.godot');orig=old['project.godot'].decode()
assert p.replace('0.11.3','0.11.2').replace('config/windows_native_icon="res://assets/ui/dawn_windows.ico"\n','')==orig
for n in ['scripts/core/save_system.gd','scripts/core/game_state.gd','scripts/core/window_display.gd','scripts/core/access_settings.gd','scripts/core/audio_settings.gd','scripts/core/memory_lifecycle.gd','default_bus_layout.tres']:
    assert now[n]==old[n],n
print('Identidade do projeto, schema e configurações preservados.')
c=configparser.ConfigParser(interpolation=None);c.read_string(read('export_presets.cfg'))
strip=lambda v:v.strip('"')
public=c['preset.0'];qa=c['preset.1']
for i,name,feature in [(0,'Windows x64 - Demo','dawn_public'),(1,'Windows x64 - Teste interno','dawn_qa')]:
    s=c[f'preset.{i}'];o=c[f'preset.{i}.options']
    assert strip(s['name'])==name and strip(s['platform'])=='Windows Desktop' and strip(s['custom_features'])==feature
    assert strip(s['export_filter'])=='all_resources' and '*.json' in strip(s['include_filter']).split(',')
    assert strip(o['binary_format/architecture'])=='x86_64' and o['binary_format/embed_pck']=='false' and o['codesign/enable']=='false'
    assert o['application/modify_resources']=='true' and strip(o['application/file_version'])=='0.11.3.0' and strip(o['application/product_version'])=='0.11.3.0'
    assert strip(o['application/icon'])[6:] in now
    assert strip(s['export_path']).endswith('.exe') and (root/strip(s['export_path'])).parent.is_dir()
    assert o['shader_baker/enabled']=='false'
print('Dois presets Windows x64, JSON bruto, PCK separado, ícone e versão conferidos.')
# Verify all known references resolve. Strings in the router are route names, not preloads.
refs=set();scene_count=0
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
    if n.endswith('.tscn'):
        scene_count+=1
        ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',read(n)))
        uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',read(n)))
        assert uses<=ids,(n,uses-ids)
print(f'{len(refs)} referências internas; {scene_count} tabelas de recursos de cena verificadas.')
patterns=strip(public['exclude_filter']).split(','); qa_patterns=strip(qa['exclude_filter']).split(',')
def excluded(n,p=patterns):return any(fnmatch.fnmatchcase(n,x) for x in p)
router=read('scripts/core/scene_router.gd');menu=read('scripts/menus/main_menu.gd');probe=read('scripts/core/performance_probe.gd')
assert 'return OS.is_debug_build() and not OS.has_feature("dawn_public")' in router
assert '\tif SceneRouter.technical_enabled():\n\t\t_build_labs()' in menu
assert '\tif not SceneRouter.technical_enabled() or current_page not in ["main", "labs"]:' in menu
assert 'if not SceneRouter.technical_enabled():\n\t\tset_process(false)\n\t\treturn' in probe
routes=dict(re.findall(r'const (\w+) := "res://([^\"]+)"',router))
allowed_routes=['MAIN_MENU','OPENING','BEDROOM','HALLWAY','LIVING_KITCHEN','HOUSE_COMPLETE']
assert 'path not in ['+', '.join(allowed_routes)+']' in router
for k,v in routes.items():
    assert not excluded(v,qa_patterns),v
    if k in allowed_routes or k=='SUMMER_PREVIEW':assert not excluded(v),v
    else:assert excluded(v),v
# Scan strong references from all nonexcluded runtime files (including shared base scenes).
strong=set()
for n in now:
    if excluded(n) or Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'(?:path=|preload\(|load\(|read_json\(|="\*)"?(res://[^"\s\)]+)', "\n".join(line for line in read(n).splitlines() if not line.lstrip().startswith("#"))):
        if '%' in ref or ref.endswith('/'):continue
        dest=ref[6:];assert dest in now and not excluded(dest),(n,dest);strong.add(dest)
for n in now:
    if n.startswith('data/') and n.endswith('.json'):
        assert not excluded(n);json.loads(read(n))
        for path in re.findall(r'res://[^"\s]+',read(n)):
            assert path[6:] in now and not excluded(path[6:]),(n,path)
for n in ['scenes/cinematics/summer_preview.tscn','scripts/cinematics/summer_preview.gd','assets/audio/cinematics/preview_music_097.wav','assets/audio/cinematics/preview_sfx_097.wav','scripts/core/performance_probe.gd','docs/house_layout.json']:
    assert not excluded(n)
print(f'{len(strong)} dependências fortes conferidas contra os filtros públicos; dados JSON e recursos compartilhados incluídos.')
# ICO directory sizes and valid PNG/DIB payload ranges.
blob=now['assets/ui/dawn_windows.ico'];reserved,typ,count=struct.unpack_from('<HHH',blob)
assert (reserved,typ,count)==(0,1,7)
sizes=[]
for i in range(count):
    w,h,_,_,_,_,size,off=struct.unpack_from('<BBBBHHII',blob,6+16*i);assert w==h and off+size<=len(blob);sizes.append(w or 256)
assert sizes==[16,24,32,48,64,128,256],sizes
print('ICO: 7 resoluções, de 16 a 256 px, cabeçalhos válidos.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if result.returncode==0 else 'FAIL')
    if result.returncode: print(result.stderr[-800:])
print('Auditoria estática. Godot/PowerShell indisponíveis; exportação, compilação e execução não verificadas.')
