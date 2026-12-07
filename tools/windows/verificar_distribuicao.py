"""Verificação offline, somente leitura, da pasta exportada. Python 3.8+.
Uso: python verificar_distribuicao.py CAMINHO --modo Demo [--saida relatorio.json]
Não executa o jogo, não verifica a autenticidade de manifestos sem origem confiável.
"""
import argparse, hashlib, json, re, struct, sys
from pathlib import Path, PurePosixPath


def digest(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()


def check_pe(path):
    with path.open('rb') as f:
        head = f.read(64)
        if len(head) != 64 or head[:2] != b'MZ':
            return False
        offset = struct.unpack_from('<I', head, 60)[0]
        if offset < 64 or offset + 26 > path.stat().st_size:
            return False
        f.seek(offset)
        pe = f.read(26)
        return (pe[:4] == b'PE\0\0' and pe[4:6] == b'\x64\x86'
                and struct.unpack_from('<H', pe, 20)[0] >= 2
                and pe[24:26] == b'\x0b\x02')


def verify(root, mode):
    root = Path(root).resolve(strict=True)
    if not root.is_dir():
        raise ValueError('Informe uma pasta extraída, não um ZIP.')
    errors, warnings = [], []
    files = {}
    for p in sorted(root.rglob('*')):
        if p.is_symlink():
            errors.append('Link simbólico não permitido: ' + p.relative_to(root).as_posix())
        elif p.is_file() and p.name != '.gdignore':
            files[p.relative_to(root).as_posix()] = p
    base = 'Dawn_Yokai_Mysteries' + ('_QA' if mode == 'QA' else '')
    for name in (base + '.exe', base + '.pck'):
        if name not in files or files[name].stat().st_size == 0:
            errors.append('Ausente ou vazio: ' + name)
    exe, pck = files.get(base + '.exe'), files.get(base + '.pck')
    if exe and not check_pe(exe):
        errors.append('EXE sem cabeçalho PE32+ x64 válido.')
    if pck:
        with pck.open('rb') as f:
            if f.read(4) != b'GDPC':
                errors.append('PCK sem assinatura GDPC.')
    for name in ('LEIA-ME.txt', 'MANUAL.txt', 'NOTAS_DE_LANCAMENTO.txt', 'CREDITOS.txt', 'LICENCAS.txt', 'GODOT_COPYRIGHT.txt'):
        if name not in files or not files[name].stat().st_size:
            warnings.append('Documento ausente ou vazio: ' + name)
    for name in files:
        if (name.lower().endswith(('.gd', '.tscn', '.godot', '.ps1', '.py')) or
                any(part in ('.godot', 'diagnostics', 'saves', '__pycache__') for part in PurePosixPath(name.lower()).parts)):
            errors.append('Arquivo de desenvolvimento ou dado local na distribuição: ' + name)
    hashes = {n: digest(p) for n, p in files.items() if n != 'SHA256SUMS.txt'}
    manifest = files.get('SHA256SUMS.txt')
    if manifest:
        declared = {}
        for i, line in enumerate(manifest.read_text(encoding='utf-8-sig').splitlines(), 1):
            if not line.strip():
                continue
            m = re.fullmatch(r'([0-9a-fA-F]{64})  (.+)', line)
            if not m:
                errors.append(f'Manifesto: linha inválida {i}'); continue
            h, name = m.groups()
            path = PurePosixPath(name)
            if (path.is_absolute() or '\\' in name or ':' in name or '..' in path.parts or path.as_posix() != name or name in declared or name == 'SHA256SUMS.txt'):
                errors.append(f'Manifesto: caminho inválido ou duplicado na linha {i}'); continue
            declared[name] = h.lower()
        for name in sorted(declared.keys() - hashes.keys()):
            errors.append('Arquivo declarado ausente: ' + name)
        for name in sorted(hashes.keys() - declared.keys()):
            errors.append('Arquivo não declarado: ' + name)
        for name in sorted(hashes.keys() & declared.keys()):
            if hashes[name] != declared[name]:
                errors.append('SHA-256 divergente: ' + name)
    else:
        warnings.append('Sem SHA256SUMS.txt: hashes calculados, mas não comparados com manifesto.')
    return {'versao_alvo': '1.0.0', 'modo': mode, 'arquivos': len(files),
            'bytes': sum(p.stat().st_size for p in files.values()),
            'manifesto_presente': bool(manifest), 'erros': errors, 'avisos': warnings,
            'resultado': 'falhou' if errors else ('com_ressalvas' if warnings else 'verificado'),
            'sha256': hashes, 'limites': 'Cabeçalhos e integridade local, não prova execução, versão interna, autenticidade, licenças ou segurança.'}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('pasta', type=Path); ap.add_argument('--modo', choices=['Demo', 'QA'], default='Demo')
    ap.add_argument('--saida', type=Path)
    args = ap.parse_args()
    try:
        if args.saida and args.pasta.resolve() in args.saida.resolve().parents:
            raise ValueError('Salve o relatório fora da pasta distribuída.')
        report = verify(args.pasta, args.modo)
        content = json.dumps(report, ensure_ascii=False, indent=2)
        if args.saida:
            with args.saida.open('x', encoding='utf-8') as f: f.write(content + '\n')
        print(content)
        return 1 if report['erros'] else (2 if report['avisos'] else 0)
    except (OSError, ValueError) as exc:
        print('Verificação interrompida: ' + str(exc), file=sys.stderr); return 1

if __name__ == '__main__':
    sys.exit(main())
