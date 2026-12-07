"""Consolidation audit for 0.7.9. Requires Python 3 and NumPy for the skirt check.
Usage: python docs/tools/validate_stage_088.py [path-to-approved-0.7.8.zip]
Does not launch Godot or assert rendering/runtime success.
"""
from pathlib import Path
import json, re, subprocess, sys, zipfile
ROOT = Path(__file__).resolve().parents[2]
CHECKS = [
    'docs/tools/validate_house_exit_077.py',
    'docs/tools/validate_departure_075.py',
    'docs/tools/validate_revision_074.py',
    'docs/tools/validate_breakfast_072.py',
    'documentation/tools/validate_gait_053.py',
    'documentation/tools/validate_skirt_054.py',
]
VERSION_FILES = {
    'project.godot', 'scripts/player/family_model_preview.gd',
    'scripts/player/bedroom_prototype.gd', 'scripts/player/breakfast_preview.gd',
    'scripts/interaction/house_area.gd', 'scripts/menus/main_menu.gd',
    'scenes/menus/main_menu.tscn', 'scenes/chapter_01/house_complete.tscn',
}
NEW_FILES = {'docs/tools/validate_stage_088.py', 'documentation/VALIDACAO_079.txt', 'documentation/ACEITACAO_088.md'}
for check in CHECKS:
    print(f'--- {check}', flush=True)
    subprocess.run([sys.executable, str(ROOT/check)], cwd=ROOT, check=True)
for f in ROOT.rglob('*.json'):
    json.loads(f.read_text(encoding='utf-8'))
state = (ROOT/'scripts/core/game_state.gd').read_text()
assert 'flags.clear()' in state and 'outfit = "pajamas"' in state
assert 'return has_flag("dressed") and owns("backpack")' in state
chapter = json.loads((ROOT/'data/chapters/chapter_01.json').read_text())
maps = {m['id']:m for m in chapter['maps']}
assert set(maps['dawn_bedroom']['required_flags']) == {'dressed','backpack_collected'}
assert set(maps['dawn_bedroom']['optional_flags']) == {'phone_collected','keys_collected'}
assert set(maps['living_kitchen']['required_flags']) == {'dressed','backpack_collected','breakfast_completed','phone_collected','keys_collected'}
seq = (ROOT/'scripts/dialogue/breakfast_sequence.gd').read_text()
assert not re.search(r'\bvar\s+basis\b', seq)
assert 'func _route(origin_position: Vector3, destination: Vector3)' in seq
assert 'func start()' in seq
assert 'finished = GameState.has_flag("breakfast_completed")' in seq
assert 'GameState.set_flag("steve_departed")' in seq
assert 'GameState.set_flag("breakfast_completed")' in seq
assert 'GameState.reset_session()' in (ROOT/'scripts/menus/main_menu.gd').read_text()
assert 'GameState.reset_session()' in (ROOT/'scripts/ui/house_complete.gd').read_text()
for f in VERSION_FILES:
    assert '0.7.9' in (ROOT/f).read_text(), f
print('JSON, objective metadata, reset hooks, continuity hooks and corrected identifiers: OK (source checks).')
if len(sys.argv) > 1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        assert z.testzip() is None
        previous = {n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
    current = {p.relative_to(ROOT).as_posix():p.read_bytes() for p in ROOT.rglob('*') if p.is_file() and '.godot' not in p.parts and '__pycache__' not in p.parts}
    assert set(previous)<=set(current)
    assert set(current)-set(previous)==NEW_FILES, set(current)-set(previous)
    changed = {n for n in previous if current[n]!=previous[n]}
    assert changed==VERSION_FILES|{'README.md'}, changed
    for n in VERSION_FILES:
        expected=previous[n].replace(b'0.7.8', b'0.7.9').replace(b'Etapa 8.7',b'Etapa 8.8')
        assert current[n]==expected, n
    assert current['README.md'].endswith(previous['README.md'])
    print(f'Baseline comparison: {len(previous)-len(changed)}/{len(previous)} unchanged; {len(changed)} version/documentation changes; {len(NEW_FILES)} added; no deletions.')
else:
    print('Baseline byte comparison skipped (pass approved ZIP path to enable it).')
print('Static consolidation passed. Engine import, compilation, gameplay and FPS are NOT tested here.')
