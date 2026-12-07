"""Auditoria da consolidação 1.0.0. Uso: python .../validate_release_100.py ZIP_BASE_0114. Não executa Godot."""
from pathlib import Path
import sys, zipfile, tempfile, struct, importlib.util, configparser, subprocess, os, csv, hashlib, json
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'__pycache__','.godot'}.intersection(p.parts)}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version_only={'project.godot','export_presets.cfg','scenes/chapter_01/house_complete.tscn',*['scripts/player/'+x+'_preview.gd' for x in ['family_model','breakfast','jun_model','creature_model']]}
assert all(now[n].replace(b'1.0.0',b'0.11.4')==old[n] for n in version_only)
menu='scripts/menus/main_menu.gd'
assert now[menu].decode().replace('Demo 1.0.0; consulte os avisos da distribuição.','Edição de teste; publicação pendente de revisão de direitos.')==old[menu].decode()
protected=[n for n in old if n.startswith(('scripts/','assets/','data/','scenes/')) and n not in version_only|{menu}]
assert all(now[n]==old[n] for n in protected)
expected=version_only|{menu,'README.md','distribution/LEIA-ME.txt','distribution/CREDITOS.txt','distribution/LICENCAS.txt','tools/windows/Exportar-Windows.ps1','tools/windows/verificar_distribuicao.py','tools/windows/Testes-Demo.html'}
assert changed==expected,changed^expected
print(f'{len(old)-len(changed)}/{len(old)} arquivos-base idênticos; {len(changed)} modificados; {len(protected)} arquivos de recursos/scripts protegidos; nenhum excluído.')
print('Identidade 1.0.0; perfis somente versão; nome, saves, configurações, caches, modelos e narrativa preservados.')
with (root/'documentation/INVENTARIO_DIREITOS_100.csv').open(encoding='utf-8-sig') as f: inv=list(csv.DictReader(f))
assert len(inv)==len({row['arquivo'] for row in inv})
for row in inv:
    path=root/row['arquivo'];assert path.stat().st_size==int(row['bytes']) and hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256']
    assert row['status_direitos']=='PENDENTE'
print(f'Inventário: {len(inv)} hashes conferidos; direitos pendentes de confirmação.')
base=json.loads((root/'documentation/BASELINE_QA_114.json').read_text());assert base['quadros']==259086 and base['amostras']==3558 and len(base['partes'])==6
print('Baseline QA 0.11.4 preservada em resumo agregado, não telemetria da 1.0.0.')
spec=importlib.util.spec_from_file_location('verify',root/'tools/windows/verificar_distribuicao.py');v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v)
checks=0
def check(x):
    global checks
    assert x;checks+=1
with tempfile.TemporaryDirectory() as d:
    p=Path(d);base='Dawn_Yokai_Mysteries';exe=p/(base+'.exe');pck=p/(base+'.pck');manifest=p/'SHA256SUMS.txt'
    pe=bytearray(128);pe[:2]=b'MZ';struct.pack_into('<I',pe,60,64);pe[64:68]=b'PE\0\0';struct.pack_into('<H',pe,68,0x8664);struct.pack_into('<H',pe,84,2);struct.pack_into('<H',pe,88,0x20b)
    exe.write_bytes(pe);pck.write_bytes(b'GDPCsynthetic')
    for name in ('LEIA-ME.txt','MANUAL.txt','NOTAS_DE_LANCAMENTO.txt','CREDITOS.txt','LICENCAS.txt','GODOT_COPYRIGHT.txt'): (p/name).write_text('synthetic')
    def write_manifest():manifest.write_text('\n'.join(f'{v.digest(f)}  {f.name}' for f in sorted(p.iterdir()) if f!=manifest)+'\n')
    check(v.verify(p,'Demo')['resultado']=='com_ressalvas');write_manifest();check(v.verify(p,'Demo')['resultado']=='verificado')
    pck.write_bytes(b'GDPCchanged');check(any('divergente' in e for e in v.verify(p,'Demo')['erros']));pck.unlink();check(any('Ausente' in e for e in v.verify(p,'Demo')['erros']));pck.write_bytes(b'bad');check(any('GDPC' in e for e in v.verify(p,'Demo')['erros']));pck.write_bytes(b'GDPCsynthetic')
    exe.write_bytes(b'MZ');check(any('PE32+' in e for e in v.verify(p,'Demo')['erros']));exe.write_bytes(pe)
    check(v.verify(p,'QA')['resultado']=='falhou');(p/'source.gd').write_text('x');check(any('desenvolvimento' in e for e in v.verify(p,'Demo')['erros']));(p/'source.gd').unlink()
    (p/'extra.dll').write_bytes(b'extra');check(any('não declarado' in e for e in v.verify(p,'Demo')['erros']));(p/'extra.dll').unlink()
    manifest.write_text(manifest.read_text()+'0'*64+'  ../escape\n');check(any('caminho inválido' in e for e in v.verify(p,'Demo')['erros']));write_manifest()
    manifest.write_text(manifest.read_text()+manifest.read_text().splitlines()[0]+'\n');check(any('duplicado' in e for e in v.verify(p,'Demo')['erros']));write_manifest()
    (p/'GODOT_COPYRIGHT.txt').unlink();write_manifest();check(v.verify(p,'Demo')['resultado']=='com_ressalvas')
print(f'{checks}/{checks} testes sintéticos de integridade passaram. Nenhum EXE real executado.')
for n in ['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']:
    r=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'});print(n,'PASS' if r.returncode==0 else 'FAIL');
    if r.returncode: print(r.stderr[-500:])
print('Godot e PowerShell indisponíveis; exportação e execução local pendentes. Formulário offline não mede hardware automaticamente.')
