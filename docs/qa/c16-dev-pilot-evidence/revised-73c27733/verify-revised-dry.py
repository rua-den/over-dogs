from pathlib import Path
import sys,json
sys.path.insert(0,'/tmp/oddev021baseline')
from packutil import parse,uid_cache,sha
D=Path(__file__).resolve().parent
prior=D.parent/'overdogs-p025-artifacts'
old=prior/'candidate/index.pck';dry=D/'revised-dry/local.pck'
br,b=parse(old);ar,a=parse(dry)
added=set(a)-set(b);removed=set(b)-set(a)
assert not removed and added=={'ui/gate_display.gdc','ui/gate_display.gd.remap'},(added,removed)
scene=next(k for k in b if k.endswith('-main.scn'));uid='.godot/uid_cache.bin'
changed={k for k in b if a[k]!=b[k]}
expect={'battle/dog_battle.gdc','battle/late_terrain.gdc','meta/game_data.gdc','meta/progression.gdc','meta/player.gdc','ui/main.gdc','data/campaign.json','ui/board.gdc','ui/battle_fx/director.gdc','ui/battle_screen.gdc','ui/screens/map.gdc','ui/screens/home.gdc','ui/screens/reward.gdc','ui/i18n/catalog.gdc','project.binary'}
assert changed-{scene,uid}==expect,(changed-expect,expect-changed)
assert a[scene][:685]+a[scene][689:]==b[scene][:685]+b[scene][689:]
u=uid_cache(a[uid]);v=uid_cache(b[uid]);assert len(u)==380 and len(v)==379 and all(k in u and u[k]==v[k] for k in v)
new_uid={k:d for k,d in u.items() if k not in v};assert len(new_uid)==1 and any('gate_display.gd' in str(x) for x in new_uid.keys()),new_uid
old_catalog=json.loads(b['data/campaign.json']);new_catalog=json.loads(a['data/campaign.json']);assert old_catalog['stages']==new_catalog['stages'][:-1] and old_catalog['chapters']==new_catalog['chapters'][:-1] and len(new_catalog['stages'])==91 and len(new_catalog['chapters'])==16
assert a['project.binary'].count(b'28.12.2026-patch026')==1 and a['project.binary'].replace(b'28.12.2026-patch026',b'28.12.2026-patch025')==b['project.binary']
ctex={k for k in b if k.endswith('.ctex')};assert len(ctex)==298 and all(a[k]==b[k] for k in ctex)
priorp=prior/'proof/candidate-native-preparation';p=D/'revised-dry/proof';r=json.load(open(p/'receipt.json'));o=json.load(open(priorp/'receipt.json'));post=json.load(open(p/'post-export-cache.json'))
assert r['status']=='PREPARED_NATIVE_EXACT' and r['exported_textures_native_exact']==298 and r['lossy_encoded_exact']==19 and r['selected_lossless']==279 and r['excluded_encoded_exact']==2
assert r['stock_ctex_sha256']==o['stock_ctex_sha256'] and r['prepared_ctex_sha256']==o['prepared_ctex_sha256']
assert all(r['prepared_ctex_sha256'][k]==sha(a[k]) for k in ctex)
assert post['status']=='POST_EXPORT_CACHE_EXACT' and post['prepared_receipt_sha256']==sha((p/'receipt.json').read_bytes()) and post['all_ctex']==300
assert len(r['original_source_files'])==1109
def read_dec(path):
 rows=[json.loads(l[7:]) for l in path.read_text().splitlines() if l.startswith('DECODE ')]
 assert len(rows)==298 and all(x['all_mips_exact'] and x['baseline']==x['variant'] and set(x['baseline'])=={'bytes','compressed_image','decoded_sha256','format','mips','size'} for x in rows)
 return {x['name']:x for x in rows}
assert read_dec(p/'native-decode.log')==read_dec(priorp/'native-decode.log')
assert len(ar)-len(br)<=50000 and 24000000-len(ar)>=250000
held_raw,held=parse(D/'final-dry/local.pck')
assert set(held)==set(a)
held_changed={k for k in held if held[k]!=a[k]}
assert held_changed-{scene,uid}=={'ui/board.gdc'}
assert a[scene][:685]+a[scene][689:]==held[scene][:685]+held[scene][689:]
assert uid_cache(a[uid])==uid_cache(held[uid])
receipt={'held_prerevision_sha':sha(held_raw),'held_to_revised_stable_changed':['ui/board.gdc'],'status' :'PASS_REVISED_NATIVE_DRY_NOT_RELEASE','candidate_commit':'73c2773339643356000dc7d085c8eb29ee0c0b6a','candidate_root':'289e2a990488ba4f7b11e73ebb09ac29e0796c83','candidate_game':'fce49a7cec1296ae3e163d9ce851e5ecec717504','baseline_live_pck_sha':sha(br),'baseline_bytes':len(br),'dry_pck_sha':sha(ar),'dry_bytes':len(ar),'delta':len(ar)-len(br),'headroom':24000000-len(ar),'usable_above_reserve':24000000-len(ar)-250000,'all_md5':len(a),'old_uid_pairs_exact':379,'new_uid':new_uid,'old_ctex_encoded_exact':298,'all_19_lossy_exact':True,'native_mip_exact':298,'same_300_cache_after_export':True,'all_old_campaign_rows_chapters_exact':True,'only_project_version_changed':True,'changed_payloads':sorted(changed),'added_payloads':sorted(added),'added_sha':{k:sha(a[k]) for k in sorted(added)},'old90_paired_trace_sha':'4e7f09fcfff4fbe806e868fa14accdcedcca901b8bcf2678c8b5cd79b4961b46','old90_battles':180,'runtime_web':'NOT_RUN_DRY','not_deployed':True}
(D/'DEV-revised-dry-pack-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n');print(json.dumps(receipt,indent=2))
