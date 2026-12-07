"""Verificações estáticas da revisão; não executa o motor Godot."""
from pathlib import Path
import sys, zipfile, re, csv, io
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={n for n in old if Path(n).suffix in ('.gd','.tscn','.godot') and b'0.11.0' in old[n]}
assert changed==version|{'README.md','scripts/core/performance_probe.gd'},changed
for n in version:
    if n=='scripts/core/performance_probe.gd':continue
    expected=old[n].replace(b'0.11.0',b'0.11.0.1')
    if n.endswith('main_menu.gd'):expected=expected.replace('Etapa 11.1 • F11'.encode(),'Etapa 11.1 • Revisão • F11'.encode())
    assert now[n]==expected,n
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados; nenhum excluído.')
s=now['scripts/core/performance_probe.gd'].decode(); prev=old['scripts/core/performance_probe.gd'].decode()
assert 'func _input(' not in s and 'KEY_F8' not in s and 'KEY_F9' not in s
assert 'Node.PROCESS_MODE_ALWAYS' in s and 'OS.is_debug_build()' in s and 'set_process(false)' in s
assert 'button.focus_mode = Control.FOCUS_NONE' in s and 'button.pressed.connect(callback)' in s
for caption,callback in [('Iniciar diagnóstico','_toggle_collection'),('Marcar trecho','_mark'),('Abrir relatórios','_open_folder')]:
    assert f'_button(bar, "{caption}", {callback})' in s
assert 'marker_button.disabled = not recording' in s and 'folder_button.disabled = recording' in s
assert 'OS.shell_open(path)' in s and 'ProjectSettings.globalize_path(ROOT)' in s and 'DirAccess.make_dir_recursive_absolute(absolute)' in s
assert 'if export_pending:\n\t\t_export()' in s and 'export_pending = true' in s and 'export_pending = false\n\tlast_folder = absolute' in s
assert 'while DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(export_folder)):' in s
assert 'if write_error:' in s and 'frames.close()' in s and 'samples.close()' in s and 'report.close()' in s
assert 'SaveSystem' not in s and 'GameState' not in s and 'get_tree().paused =' not in s
# Verify the metrics, limits, exact header formats, per-frame logic, and percentile algorithm were preserved.
for name,next_name in [('_sample','_stats'),('_stats','_finish')]:
    assert s.split('func '+name+'(')[1].split('func '+next_name+'(')[0]==prev.split('func '+name+'(')[1].split('func '+next_name+'(')[0]
for name in ['MAX_FRAMES','MAX_SECONDS','SAMPLE_US']:
    assert re.search(r'const '+name+r'[^\n]+',s).group()==re.search(r'const '+name+r'[^\n]+',prev).group()
headers=re.findall(r'store_csv_line\(PackedStringArray\(\[("[^\n]+)\]\)\)',s)
assert headers==re.findall(r'store_csv_line\(PackedStringArray\(\[("[^\n]+)\]\)\)',prev)
assert [len(next(csv.reader(io.StringIO(h)))) for h in headers]==[6,20]
for f in ['frames.csv','monitors.csv','summary.json']:
    assert f in s
print('Verificações de atalhos, botões, exportação, caminhos, retry, métricas e formato CSV: OK (estáticas).')
refs=set()
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',now[n].decode()):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
print(f'{len(refs)} referências res:// verificadas.')
print('Godot indisponível; validação de execução pendente.')
