import json,sys
a,b=[json.load(open(p)) for p in sys.argv[1:]]
assert a['fails']==b['fails']==0 and a['ordinary_stages']==b['ordinary_stages']==[51,52,53,54,55,57,58,59,60]
assert a['checks']==b['checks']
for key in ('cua-da','cua-gom'):
 assert a['definitions'][key]==b['definitions'][key] and a['preview'][key]==b['preview'][key]
def withoutart(d):
 return {k:v for k,v in d.items() if k not in ('art','art_note')}
assert withoutart(a['definitions']['cua-dong'])==withoutart(b['definitions']['cua-dong'])
assert a['definitions']['cua-dong']['art']=='kiln-crab' and b['definitions']['cua-dong']['art']=='cua-dong'
x,y=a['actual_setup_placements'],b['actual_setup_placements']
assert len(x)==len(y)==23
n=0
for r,s in zip(x,y):
 assert withoutart(r)==withoutart(s)
 if r['id']=='cua-dong':
  assert r['art']=='kiln-crab' and s['art']=='cua-dong';n+=1
 else:assert r==s
assert n==19
assert b['preview']['cua-dong']['texture_path']=='res://assets/sprites/cua-dong_idle.png'
assert b['preview']['cua-dong']['texture_data_sha']!=b['preview']['cua-da']['texture_data_sha']
print(json.dumps({'setup_placements':len(x),'ordinary_new_art':n,'ordinary_stages':b['ordinary_stages'],'old_boss_gom_art_preview_texture_exact':True,'stats_and_placement_exact':True,'candidate_preview':b['preview']['cua-dong']},indent=2))
