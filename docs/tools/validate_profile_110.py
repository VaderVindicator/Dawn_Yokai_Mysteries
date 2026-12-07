"""Auditoria estática e modelo matemático; não executa a Godot."""
from pathlib import Path
import math,re,sys,zipfile,subprocess,os
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version={n for n in old if Path(n).suffix in ('.gd','.tscn','.godot') and b'0.10.0' in old[n]}
assert changed==version|{'README.md'},changed
for n in version:
    expected=old[n].replace(b'0.10.0',b'0.11.0')
    if n.endswith('main_menu.gd'):expected=expected.replace('Etapa 10.10 • F11'.encode(),'Etapa 11.1 • F11'.encode())
    if n=='project.godot':expected=expected.replace(b'SaveSystem="*res://scripts/core/save_system.gd"',b'SaveSystem="*res://scripts/core/save_system.gd"\nPerformanceProbe="*res://scripts/core/performance_probe.gd"')
    assert now[n]==expected,n
print(f'{len(old)-len(changed)}/{len(old)} arquivos anteriores idênticos; {len(changed)} modificados apenas versão/README/autoload; nenhum excluído.')
s=now['scripts/core/performance_probe.gd'].decode()
assert 'OS.is_debug_build()' in s and 'set_process_input(false)' in s and 'set_process(false)' in s
assert 'KEY_F8' in s and 'KEY_F9' in s and 'event.echo' in s and 'MAX_FRAMES := 120000' in s and 'MAX_SECONDS := 900.0' in s
assert 'Time.get_ticks_usec()' in s and 'if last_frame != 0:' in s and 'scene != previous_scene' in s
assert 'paused' in s and 'store_csv_line' in s and 'summary.json' in s and 'frames.csv' in s and 'monitors.csv' in s
assert 'get_error()' in s and 'make_dir_recursive_absolute' in s and 'get_tree().paused =' not in s
assert 'SaveSystem' not in s and 'GameState' not in s and 'WindowDisplay.active.duplicate()' in s
assert '1000.0 * count / maxf(sum, 0.001)' in s and 'ceili(count * 0.99) - 1' in s
# Independent reference, verify constant and mixed distributions and thresholds.
def stats(xs):
    y=sorted(xs);n=len(y)
    return [1000*n/sum(y),*[y[math.ceil(n*p)-1] for p in (.5,.95,.99)],max(y),sum(x>1000/60 for x in y),sum(x>1000/30 for x in y)]
count=0
for n in [1,2,10,99,100,120,1000]:
    for ms in [1000/144,10,1000/60,1000/30,50,100]:
        fps,p50,p95,p99,peak,slow,severe=stats([ms]*n)
        assert math.isclose(fps,1000/ms) and p50==p95==p99==peak==ms and slow==n*(ms>1000/60) and severe==n*(ms>1000/30)
        count+=1
assert stats([5]*98+[20,100])[1:]==[5,5,20,100,2,1]
print(f'{count+1} verificações matemáticas independentes de FPS, percentis e limiares.')
refs=set()
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',now[n].decode()):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref);refs.add(ref)
print(f'{len(refs)} referências res:// verificadas; recursos, saves, configurações e transições preservados.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    r=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n,'PASS' if r.returncode==0 else 'FAIL',flush=True)
    if r.returncode: print(r.stderr[-700:],flush=True)
print('Godot indisponível; compilação, captura real e desempenho devem ser testados localmente.')
