"""Analisa uma sessão normal ou pasta serie_... da 0.11.2. Somente Python padrão.
Uso: python docs/tools/analyze_stability_112.py caminho_da_pasta
"""
from pathlib import Path
import csv,json,math,statistics,sys
from collections import defaultdict

def analyze(path):
    path=Path(path)
    reports=sorted(path.glob('parte_*/summary.json')) if path.is_dir() else [path]
    if not reports and (path/'summary.json').is_file():reports=[path/'summary.json']
    if not reports:raise ValueError('Nenhum summary.json localizado.')
    all_frames=[];samples=[];ids=set();parts=[];gaps=0.;duration=0.;issues=[]
    for report in reports:
        s=json.loads(report.read_text(encoding='utf-8-sig'));ids.add(s.get('series_id',''));parts.append(s.get('series_part',1))
        with (report.parent/'frames.csv').open(encoding='utf-8-sig',newline='') as f:
            frames=[float(row['frame_ms']) for row in csv.DictReader(f)]
        with (report.parent/'monitors.csv').open(encoding='utf-8-sig',newline='') as f:
            rows=list(csv.DictReader(f))
        if len(frames)!=s.get('overall',{}).get('frames',0) or len(rows)!=s.get('monitor_samples',0):raise ValueError(f'Contagem inconsistente: {report}')
        if any(not math.isfinite(x) or x<=0 for x in frames):raise ValueError(f'Intervalos inválidos: {report}')
        if any(None in row or any(v is None for v in row.values()) for row in rows):raise ValueError(f'Colunas incompletas: {report}')
        thresholds=s.get('frame_thresholds_ms',[1000/60,1000/30,100])
        for limit,key in zip(thresholds,['over_16_67_ms','over_33_33_ms','over_100_ms']):
            if key in s.get('overall',{}) and sum(x>limit for x in frames)!=s['overall'][key]:issues.append(f'{report.parent.name}: divergência {key}')
        for row in rows:
            row['_t']=float(row.get('series_elapsed_ms',float(row['elapsed_ms'])+s.get('series_offset_ms',0)))
            samples.append(row)
        all_frames.extend(frames);gaps+=s.get('previous_export_gap_ms',0);duration+=sum(frames)
        print(f"Parte {parts[-1]} | {len(frames)} quadros | {len(rows)} monitores | {s.get('reason','')} | operações descartadas {s.get('operations_dropped',0)}")
    if len(ids)>1 or parts!=list(range(1,len(parts)+1)):issues.append('Partes ausentes, duplicadas ou pertencentes a séries distintas.')
    print(f'Coleta efetiva: {duration/60000:.2f} min; lacunas declaradas de exportação: {gaps/1000:.3f} s')
    if all_frames:
        all_frames.sort();n=len(all_frames);print(f'FPS médio {1000*n/duration:.3f} | P99 {all_frames[math.ceil(.99*n)-1]:.3f} ms | maior {all_frames[-1]:.3f} ms | >100 ms: {sum(x>100 for x in all_frames)}')
    if samples:
        samples.sort(key=lambda r:r['_t'])
        metrics=['static_mib','video_mib','texture_mib','buffer_mib','nodes','resources','orphan_nodes','cache_dawn','cache_family','cache_jun','cache_face','cache_route','prepared_scenes','loading_scenes']
        print('Memória e referências: primeira / última / mínimo / máximo')
        for k in metrics:
            if not all(k in r for r in samples):continue
            a=[float(r[k]) for r in samples];assert all(math.isfinite(x) for x in a)
            print(f'{k:18} {a[0]:10.2f} {a[-1]:10.2f} {min(a):10.2f} {max(a):10.2f}')
        by=defaultdict(list)
        for r in samples:by[(r['scene'],r['paused'])].append(r)
        print('Comparação por cena/pausa: mediana das primeiras e últimas até 10 amostras (não implica vazamento).')
        for (scene,paused),rows in by.items():
            if len(rows)<20:continue
            msg=[]
            for k in ['static_mib','video_mib','resources','orphan_nodes']:
                if k not in rows[0]:continue
                a=statistics.median(float(r[k]) for r in rows[:10]);b=statistics.median(float(r[k]) for r in rows[-10:]);msg.append(f'{k}: {a:.2f} → {b:.2f}')
            print(f'{scene}|pausa={paused} ({len(rows)}): '+', '.join(msg))
    for issue in issues:print('ATENÇÃO:',issue)
    print('Memória reportada pelo motor não equivale à memória total do processo. Exportações síncronas não entram na distribuição de quadros.')
    return issues
if __name__=='__main__':
    if len(sys.argv)!=2:raise SystemExit(__doc__)
    analyze(sys.argv[1])
