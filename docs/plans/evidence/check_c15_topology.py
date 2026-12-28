from collections import deque
from itertools import combinations
from pathlib import Path
import json, math
ROOT=Path(__file__).resolve().parents[3] / 'game/data'
foes={x['id']:x for x in json.loads((ROOT/'foes.json').read_text())['foes']}
assert all(foes[x]['range']==1 and foes[x]['tag']=='rat' for x in ('chuot','chuot-lau'))
def adj(i): return [n for n in [i+5,i-1,i+1,i-5] if 0<=n<30 and abs(i//5-n//5)+abs(i%5-n%5)==1]
def bfs(start,blocks):
 d={start:0};q=deque(d)
 while q:
  h=q.popleft()
  for c in adj(h):
   if c not in blocks and c not in d:d[c]=d[h]+1;q.append(c)
 return d
stores=[20,24,27]
for m,starts,extra in [(87,{7:'chuot-lau'},set()),(88,{10:'chuot-lau',14:'chuot'},set()),(89,{6:'chuot-lau',8:'chuot-lau'},{11,13}),(90,{7:'chuot-lau',10:'chuot',14:'chuot-lau'},set())]:
 blocks={*stores,*extra}; free=set(range(15,30))-blocks; assert {22,16,18,25,29}<=free
 routes={}
 for origin,actor in starts.items():
  d=bfs(origin,blocks)
  distances={s:min(d.get(n,2000) for n in adj(s) if n not in blocks) for s in stores}
  assert all(v<1000 for v in distances.values())
  target=min(stores,key=lambda s:(distances[s],s)); steps=distances[target]
  speed=foes[actor]['speed']
  routes[origin]={'dist_by_store':distances,'nearest_without_actors':target,'min_theft_tick_if_unopposed_and_gauge_starts_0':math.ceil((steps+2)*1000/speed)}
 lay=list(combinations(sorted(free),5))
 assert len(lay)==792
 guard=[sum(bool(set(adj(origin))&set(l)) for origin in starts) for l in lay]
 print(json.dumps({'m':m,'routes':routes,'legal_5_dog_unordered_cell_sets':len(lay),'initial_adjacent_thief_counts':{str(c):guard.count(c) for c in sorted(set(guard))}}))
