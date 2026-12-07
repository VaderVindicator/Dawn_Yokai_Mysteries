"""Auditoria da revisão 0.11.4 e testes sintéticos do verificador. Não executa Godot."""
from pathlib import Path
import sys, zipfile, tempfile, struct, importlib.util, configparser, subprocess, os
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'__pycache__','.godot'}.intersection(p.parts)}
assert old.keys()<=now.keys()
changed={n for n in old if old[n]!=now[n]}
version_only={'project.godot','export_presets.cfg','scenes/chapter_01/house_complete.tscn',*['scripts/player/'+x+'_preview.gd' for x in ['family_model','breakfast','jun_model','creature_model']]}
assert all(now[n].replace(b'0.11.4',b'0.11.3')==old[n] for n in version_only)
assert changed==version_only|{'README.md','distribution/LEIA-ME.txt','distribution/LICENCAS.txt','tools/windows/Exportar-Windows.ps1'},changed
assert now['tools/windows/Exportar-Windows.ps1'].replace(rb'0\.11\.4\.0',rb'0\.11\.3\.0')==old['tools/windows/Exportar-Windows.ps1']
protected=[n for n in old if n.startswith(('scripts/','assets/','data/','scenes/')) and n not in version_only]
assert all(now[n]==old[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos-base idênticos; {len(changed)} modificados, {len(protected)} recursos/scripts protegidos; nenhum excluído.')
print('Presets, identidade, cenas e código de laboratórios: apenas versão alterada; empacotador verifica nova versão.')
spec=importlib.util.spec_from_file_location('verify',root/'tools/windows/verificar_distribuicao.py');v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v)
checks=0
def check(x):
    global checks
    assert x;checks+=1
with tempfile.TemporaryDirectory() as d:
    p=Path(d);base='Dawn_Yokai_Mysteries';exe=p/(base+'.exe');pck=p/(base+'.pck');manifest=p/'SHA256SUMS.txt'
    pe=bytearray(128);pe[:2]=b'MZ';struct.pack_into('<I',pe,60,64);pe[64:68]=b'PE\0\0';struct.pack_into('<H',pe,68,0x8664);struct.pack_into('<H',pe,84,2);struct.pack_into('<H',pe,88,0x20b)
    exe.write_bytes(pe);pck.write_bytes(b'GDPCsynthetic')
    for name in ('LEIA-ME.txt','CREDITOS.txt','LICENCAS.txt','GODOT_COPYRIGHT.txt'): (p/name).write_text('synthetic')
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
