"""Auditoria do pacote e PCM; não substitui execução da Godot. Uso: python ... base.zip"""
import sys, zipfile, wave, re, itertools, subprocess, os
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parents[2]
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    old={n.split('/',1)[1]:z.read(n) for n in z.namelist() if not n.endswith('/')}
now={p.relative_to(root).as_posix():p.read_bytes() for p in root.rglob('*') if p.is_file() and not {'.godot','__pycache__'}.intersection(p.parts)}
changed={n for n in old if old[n]!=now[n]}
allowed={'README.md','project.godot','scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd','scripts/cinematics/summer_preview.gd','scripts/player/family_model_preview.gd','scripts/player/jun_model_preview.gd','scripts/player/breakfast_preview.gd','scripts/player/creature_model_preview.gd','scenes/chapter_01/house_complete.tscn'}
assert old.keys()<=now.keys() and changed==allowed,(changed-allowed,allowed-changed)
protected=[n for n in old if n.startswith(('assets/','data/','scripts/interaction/','scripts/dialogue/','scenes/characters/','scenes/cinematics/')) or n in ('scripts/core/window_display.gd','scripts/ui/graphics_settings.gd','scripts/core/game_state.gd','scripts/core/scene_router.gd','scripts/ui/bedroom_hud.gd','scripts/ui/house_hud.gd')]
assert all(old[n]==now[n] for n in protected)
print(f'{len(old)-len(changed)}/{len(old)} arquivos intactos; {len(changed)} alterados; {len(protected)} protegidos; 0 excluídos.')
def pcm(name,n):
    with wave.open(str(root/'assets/audio/cinematics'/name),'rb') as f:
        assert (f.getnchannels(),f.getsampwidth(),f.getframerate(),f.getnframes())==(1,2,44100,n*44100)
        return np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype(np.int32)
a=pcm('wakeup_montage_089.wav',66); m=pcm('opening_music_097.wav',66); s=pcm('opening_sfx_097.wav',66)
assert np.array_equal(a,m+s); assert not np.any(s[25*44100:38*44100]); assert not np.any(m[50*44100:]); assert np.any(s[60*44100:6325*441])
for kind in ('music','sfx'): assert np.any(pcm(f'preview_{kind}_097.wav',2))
print(f'{len(a)} amostras PCM: soma exata; 2 prévias de 2 s válidas.')
count=0
for master,music,sfx in itertools.product([0,1,25,50,80,100],repeat=3):
    mg=master*music/10000; sg=master*sfx/10000
    assert 0<=mg<=1 and 0<=sg<=1
    if master==0: assert mg==sg==0
    if music==0: assert mg==0
    if sfx==0: assert sg==0
    count+=1
print(f'{count} combinações analíticas de ganho (não execução do motor).')
read=lambda n:now[n].decode()
core=read('scripts/core/audio_settings.gd'); ui=read('scripts/ui/audio_settings_panel.gd'); cine=read('scripts/cinematics/summer_preview.gd')
assert 'AudioServer.set_bus_mute(idx, percent == 0)' in core and 'cfg.save(PATH)' in core and 'confirmed = active.duplicate()' in core
assert 'AudioSettings.restore()' in ui and 'preview.stop()' in ui and 'PROCESS_MODE_ALWAYS' in ui
assert 'audio.play(elapsed)' in cine and 'effects.play(elapsed)' in cine and 'effects.pitch_scale = rate' in cine and 'effects.volume_db = gain_db' in cine and 'effects.stop()' in cine
for n in ('scripts/menus/main_menu.gd','scripts/ui/pause_menu.gd'): assert 'audio_panel.enter()' in read(n) and 'audio_panel.back_requested.connect' in read(n)
refs=set()
for n in now:
    if Path(n).suffix not in ('.gd','.tscn','.tres','.godot','.gdshader'):continue
    for ref in re.findall(r'res://[^"\s\)]+',read(n)):
        if '%' not in ref and not ref.endswith('/'):
            assert ref[6:] in now,(n,ref)
            refs.add(ref)
print(f'{len(refs)} referências internas resolvidas.')
scripts=['docs/tools/validate_house_exit_077.py','docs/tools/validate_departure_075.py','docs/tools/validate_revision_074.py','docs/tools/validate_breakfast_072.py','documentation/tools/validate_gait_053.py','documentation/tools/validate_skirt_054.py']
for n in scripts:
    result=subprocess.run([sys.executable,str(root/n)],cwd=root,capture_output=True,text=True,env={**os.environ,'OPENBLAS_NUM_THREADS':'1'})
    print(n, 'PASS' if result.returncode==0 else 'FAIL')
    if result.returncode: print(result.stderr[-800:])
print('Godot não executada. Teste local necessário.')
