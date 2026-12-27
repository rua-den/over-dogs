"""Pinned final C13 5d5758c6 release export scope and remaps, no writes."""
from check import *
from pathlib import Path
import json,re,sys,hashlib
expected_data=json.loads("{\"assets/sprites/dalmatian_run.json\":\"a57e785f284a9c094a5c12fe6d1c259908386cc4\",\"data/campaign.json\":\"8973a3802a0cc40e8dbc1e8eb55ff21f143827dd\",\"data/dogs.json\":\"c73abca0c4e8d954d06b9eb1776d0949143e33ec\",\"data/economy.json\":\"5bf032c7b0f80df5d1e3bb6a524af2fa1dd00f83\"}")
expected_import=json.loads("{\"assets/bg/ground-buu-tram.webp.import\":{\"uid\":\"uid://d3mxldeubxoqj\",\"path\":\".godot/imported/ground-buu-tram.webp-84e4b254f79c07f38d43e2ebb2d18cdb.ctex\"},\"assets/portraits/dalmatian.webp.import\":{\"uid\":\"uid://dxtg14qbopp78\",\"path\":\".godot/imported/dalmatian.webp-3aecf9888e823a7e1c54172ecc52596e.ctex\"},\"assets/sprites/dalmatian_idle.png.import\":{\"uid\":\"uid://cd6pdlh1wfqym\",\"path\":\".godot/imported/dalmatian_idle.png-ca4fef6f22f7e866eb5f9591f9358e46.ctex\"},\"assets/sprites/dalmatian_run.png.import\":{\"uid\":\"uid://okb0qk23a2yy\",\"path\":\".godot/imported/dalmatian_run.png-d52c004ecd122ef1553337fc2400caf4.ctex\"}}")
expected_scripts=json.loads("[\"battle/dog_battle.gd\",\"battle/dog_unit.gd\",\"battle/late_terrain.gd\",\"meta/challenges.gd\",\"meta/game_data.gd\",\"meta/loss_hint.gd\",\"meta/player.gd\",\"meta/progression.gd\",\"ui/battle_fx/director.gd\",\"ui/battle_fx/effect.gd\",\"ui/battle_fx/texts.gd\",\"ui/battle_screen.gd\",\"ui/bench_screen.gd\",\"ui/board.gd\",\"ui/i18n/catalog.gd\",\"ui/main.gd\",\"ui/relay_display.gd\",\"ui/result_panel.gd\",\"ui/screens/dog.gd\",\"ui/screens/dog_skill_art.gd\",\"ui/screens/dog_view.gd\",\"ui/screens/map.gd\",\"ui/screens/photo.gd\",\"ui/screens/reward.gd\",\"ui/screens/weekly.gd\",\"ui/sprite_db.gd\",\"ui/story/recruit_relay.gd\",\"ui/unit_token.gd\"]")
base=Path(sys.argv[1]).read_bytes(); cand=Path(sys.argv[2]).read_bytes()
assert sha256(base)=='9cc8928122e2944bd7dbdc0480f5b7645109e79b72eed8fd6aa0da28d6cf3eb3'
b,c=parse(base),parse(cand)
def blob(v):return hashlib.sha1(b'blob '+str(len(v)).encode()+b'\0'+v).hexdigest()
def uid(text):
    assert re.fullmatch(r'uid://[a-y0-8]+',text)
    n=0
    for x in text[6:]:
        n=n*34+'abcdefghijklmnopqrstuvwxy012345678'.index(x)
    assert n<2**63
    return n
added=set(expected_import)|{v['path'] for v in expected_import.values()}|{'assets/sprites/dalmatian_run.json','ui/relay_display.gdc','ui/relay_display.gd.remap'}
assert set(c)-set(b)==added,('unexpected add/ missing',sorted((set(c)-set(b))^added))
assert not set(b)-set(c),('unexpected removal',sorted(set(b)-set(c)))
for p,h in expected_data.items():
    assert blob(c[p])==h,('data mismatch',p,blob(c[p]),h)
expected_compiled={p+'c' for p in expected_scripts}
assert all(p in c and c[p].startswith(b'GDSC') for p in expected_compiled)
for p,v in expected_import.items():
    assert not p.removesuffix('.import') in c and v['path'] in c
    txt=c[p].decode('utf-8').rstrip('\0')
    assert re.findall(r'^path="res://([^"]+)"$',txt,re.M)==[v['path']]
    assert re.findall(r'^uid="([^"]+)"$',txt,re.M)==[v['uid']]
    assert 'type="CompressedTexture2D"' in txt and 'importer="texture"' in txt
    assert c[v['path']].startswith(b'GST2'),(v['path'],c[v['path']][:8])
    print('REMAP PASS',p,v,len(c[v['path']]),sha256(c[v['path']]))
assert c['ui/relay_display.gd.remap']==b'[remap]\n\npath="res://ui/relay_display.gdc"\n'
u,v=uids(b['.godot/uid_cache.bin']),uids(c['.godot/uid_cache.bin'])
assert len(u)==369
want={'res://'+p.removesuffix('.import'):uid(x['uid']) for p,x in expected_import.items()}
want['res://ui/relay_display.gd']=uid('uid://b66wuamq7f8v')
assert set(u)<=set(v) and all(x==v[k] for k,x in u.items()),'prior UID mutation'
assert {k:v[k] for k in set(v)-set(u)}==want,('new UID mismatch', {k:v[k] for k in set(v)-set(u)},want)
scene=next(k for k in b if k.endswith('-main.scn'))
x,y=b[scene],c[scene]
assert len(x)==len(y)==861
assert x.find(b'node_ids\0')==y.find(b'node_ids\0')==668
assert x[:685]+x[689:]==y[:685]+y[689:]
t,s,i=struct.unpack_from('<III',x,677);q,r,j=struct.unpack_from('<III',y,677)
assert (t,s,q,r)==(32,1,32,1) and 0<i<2**31 and 0<j<2**31
# Existing source main.tscn unchanged in exact source comparison, though main.gdc changed (expected C13 logic).
oldver=b'27.12.2026-patch018'; newver=b'27.12.2026-patch019'
assert b['project.binary'].count(oldver)==1 and c['project.binary'].count(newver)==1
assert b['project.binary'].replace(oldver,newver,1)==c['project.binary'],'only version may change in project'
change={k for k in set(b)&set(c) if b[k]!=c[k]}
expect=(expected_compiled-set(added))|{'data/campaign.json','data/dogs.json','data/economy.json','.godot/uid_cache.bin','project.binary'}
# Engine may leave identical random positive scene ID; if not, exact proven field check above.
print('compiled changed',sorted(change & expected_compiled), 'compiled identical despite source change',sorted(expected_compiled-set(added)-change))
assert change<=expect|{scene}, ('unexpected payload changed',sorted(change-expect-{scene}))
assert {'data/campaign.json','data/dogs.json','data/economy.json','.godot/uid_cache.bin','project.binary'}<=change
terrain_key=expected_import['assets/bg/ground-buu-tram.webp.import']['path']
assert len(c[terrain_key])==123388 and sha256(c[terrain_key])=='5f7baad2f604032bb9c0f4a8764d27991179f338015b02013d91fd6e0da37dfd', 'exact reviewed native C13 CTEX mismatch'
assert all(c[k]==b[k] for k in b if k.endswith('.ctex')),'old CTEX modified'
assert len(cand)<=23_904_376,'owner +600KB net cap'
print('PASS',len(b),'->',len(c),'entries, added',len(added),'payload changed',len(change),'UID',len(u),'->',len(v),'all prior unchanged; exact new remaps, UIDs, JSON source blobs, version-only project; one exact reviewed terrain; old textures byte-identical; owner +600KB cap PASS.')

