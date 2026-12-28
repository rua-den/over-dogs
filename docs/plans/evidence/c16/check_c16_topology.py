"""Read-only static geometry feasibility; no simulation, balance or product edits."""
from collections import deque
from itertools import combinations
import json

ROWS=[
 {"id":91,"name":"Chốt cửa đầu ngõ","walls":[],"gates":[11,13],"switches":[15,19],"initial":"left",
  "foes":[["chuot-lau",6],["bo",8],["coc",12],["doi-kho",2]]},
 {"id":92,"name":"Lối bên mái hiên","walls":[7],"gates":[11,13],"switches":[15,19],"initial":"right",
  "foes":[["chuot-lau",5],["bo",9],["qua",1],["coc",3]]},
 {"id":93,"name":"Những tấm ván mới","walls":[5,9],"gates":[11,13],"switches":[15,19],"initial":"left",
  "foes":[["chuot-lau",6],["coc",8],["bo",7],["doi-kho",0],["qua",4]]},
 {"id":94,"name":"Lối xóm mở lại","walls":[5,7,9],"gates":[11,13],"switches":[15,19],"initial":"right",
  "foes":[["chuot-lau",6],["chuot",8],["bo",0],["qua",4],["coc",2]]},
]
DEFAULT=[22,16,18,25,29]
def adjacent(i):
 return [n for n in (i-5,i-1,i+1,i+5) if 0<=n<30 and abs(i//5-n//5)+abs(i%5-n%5)==1]
def bfs(start, blocked):
 dist={start:0};q=deque([start])
 while q:
  here=q.popleft()
  for c in adjacent(here):
   if c not in blocked and c not in dist:dist[c]=dist[here]+1;q.append(c)
 return dist
def mul(a,b):return (a*b+500)//1000
def base(n):
 p=1000
 for i in range(2,n+1):p=mul(p,1055 if i<=10 else 1029)
 if n%10==0:p=mul(p,1040)
 return p
for row in ROWS:
 n=row["id"];g=row["gates"];switch=row["switches"];walls=set(row["walls"]);foes=[f[1] for f in row["foes"]]
 assert set(g).isdisjoint(walls.union(foes)) and set(switch).isdisjoint(walls.union(g))
 assert not any(c in [10,12,14] for c in walls.union(g))
 free=sorted(set(range(15,30))-walls-set(g))
 assert set(DEFAULT)<=set(free)
 metrics={}
 for state,blocked in [("left",walls|{g[1]}),("right",walls|{g[0]}),("both_open_deferred",walls)]:
  allowed=set(range(30))-blocked
  dist=bfs(min(allowed),blocked)
  assert set(dist)==allowed, (n,state,"disconnected",sorted(allowed-dist.keys()))
  vals={}
  for a in free:
   reachable=bfs(a,blocked)
   assert all(f in reachable for f in foes)
   for f in foes:
    # Static melee approach distance ignores live-unit occupancy intentionally.
    vals[(a,f)]=min(reachable.get(q,9999) for q in adjacent(f) if q in allowed)
  metrics[state]=vals
 ds=[metrics["left"][k]-metrics["right"][k] for k in metrics["left"]]
 lay=len(list(combinations(free,5)))
 initial_select={"left_only":0,"right_only":0,"both_or_neither":0}
 for f in combinations(free,5):
  which=(switch[0] in f,switch[1] in f)
  initial_select["left_only" if which==(True,False) else "right_only" if which==(False,True) else "both_or_neither"]+=1
 tune=min(range(100,5001),key=lambda t:abs(mul(base(n),t)-6635))
 print(json.dumps({"stage":n,"provisional_row":row,"raw_pm":base(n),"tune":tune,"effective_pm":mul(base(n),tune),"default_legal":True,"connected_states":["left","right","both_open_deferred"],"legal_five_cell_sets":lay,"initial_switch_options":initial_select,"static_approach_pairs":len(ds),"route_distance_diff_count":sum(x!=0 for x in ds),"max_abs_difference":max(map(abs,ds))},ensure_ascii=False))
