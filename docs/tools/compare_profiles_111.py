"""Compara duas sessões do coletor sem dependências externas. Não altera relatórios."""
import csv,json,sys
from pathlib import Path

def load(path):
    p=Path(path);s=json.loads(p.read_text(encoding='utf-8-sig'))
    with (p.parent/'frames.csv').open(encoding='utf-8-sig',newline='') as f:
        rows=list(csv.DictReader(f))
    vals=[float(row['frame_ms']) for row in rows]
    if len(vals)!=int(s['overall']['frames']) or not vals or any(x<=0 for x in vals):
        raise ValueError(f'Resumo e CSV incompatíveis: {p}')
    st=s['overall'];out={'FPS médio':st['mean_fps'],'P95 (ms)':st['p95_ms'],'P99 (ms)':st['p99_ms'],'Pior (ms)':st['max_ms'],'>33,33 ms':sum(x>1000/30 for x in vals),'>100 ms':sum(x>100 for x in vals),'Duração amostrada (s)':sum(vals)/1000}
    for scene in ['opening_story','dawn_bedroom','living_kitchen']:
        v=[float(r['frame_ms']) for r in rows if r['scene']==scene and r['paused']=='0']
        out[scene+' pico (ms)']=max(v) if v else None
    down=[];previous=''
    for r in rows:
        scene=r['scene']
        if scene=='living_kitchen' and previous=='hallway':
            down.append(float(r['frame_ms']))
        if scene!='sem_cena':previous=scene
    out['Primeira descida (intervalo de chegada, ms)']=down[0] if down else None
    return s,out

def main():
    if len(sys.argv)!=3:raise SystemExit('Uso: python compare_profiles_111.py antigo/summary.json novo/summary.json')
    a,x=load(sys.argv[1]);b,y=load(sys.argv[2])
    print(f"Versões: {a.get('version')} → {b.get('version')}")
    for field in ['graphics_at_start','window_at_start','debug','embedded','engine']:
        if a.get(field)!=b.get(field):print(f'ATENÇÃO: {field} diferente: {a.get(field)} → {b.get(field)}')
    print('Verificar também duração, percurso, condições térmicas e ajustes durante a sessão.')
    for key in x:
        v,w=x[key],y[key]
        if v is None or w is None:print(f'{key}: indisponível em uma sessão');continue
        print(f'{key}: {v:.3f} → {w:.3f} (delta {w-v:+.3f})')
    print('Tempos de operação da nova sessão (maiores 15, podem se sobrepor):')
    for event in sorted(b.get('operations',[]),key=lambda e:e['duration_ms'],reverse=True)[:15]:
        print(f"{event['duration_ms']:.2f} ms | {event['operation']} | {event.get('detail','')} | t={event['start_ms']:.2f} ms")
    if not b.get('operations'):print('Nenhuma operação registrada no novo relatório.')
if __name__=='__main__':main()
