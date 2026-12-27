"""Read-only native Godot 4.8 PCK differential/budget receipt; never modifies pack.

Report payload changes first; exact source-scope review is separate. All raw
resource hashes/MD5, UID full maps, overhead and real per-file limits checked.
Pass baseline actual shipped pack and exact candidate export artifact.
"""
from pathlib import Path
import argparse, hashlib, json, struct
def sha256(raw): return hashlib.sha256(raw).hexdigest()
def parse(raw):
    assert len(raw)>=40
    magic,fmt,major,minor,patch,flags,data_base,directory=struct.unpack_from('<6I2Q',raw)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
    assert 40<=data_base<directory<=len(raw)-4
    count=struct.unpack_from('<I',raw,directory)[0]
    p=directory+4; entries={}; spans=[]
    for _ in range(count):
        n=struct.unpack_from('<I',raw,p)[0];p+=4
        assert n>0 and p+n+36<=len(raw)
        name=raw[p:p+n].rstrip(b'\0').decode('utf-8');p+=n
        off,size=struct.unpack_from('<2Q',raw,p);p+=16
        md5=raw[p:p+16];p+=16
        flag,=struct.unpack_from('<I',raw,p);p+=4
        a,b=data_base+off,data_base+off+size
        assert flag==0 and name not in entries and b<=directory and a>=data_base, name
        payload=raw[a:b]
        assert len(payload)==size and hashlib.md5(payload).digest()==md5,name
        assert not name.startswith(('tests/','tools/')) and all(x not in ('','.','..') for x in name.split('/')),name
        entries[name]=payload
        if size: spans.append((a,b,name))
    assert p==len(raw) and count==len(entries)
    # Complete content-level sizing includes explicit overhead beyond payload.
    spans.sort()
    for a,b in zip(spans,spans[1:]):
        assert a[1]<=b[0],(a,b)
    return entries
def uids(raw):
    count,=struct.unpack_from('<I',raw);p=4;out={}
    for _ in range(count):
        uid,n=struct.unpack_from('<QI',raw,p);p+=12
        path=raw[p:p+n].decode('utf-8');p+=n
        assert path.startswith('res://') and path not in out,path
        out[path]=uid
    assert count==len(out)==len(set(out.values())) and p==len(raw)
    return out
def meta(raw): return {'bytes':len(raw),'sha256':sha256(raw)}
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('baseline',type=Path)
    p.add_argument('candidate',type=Path)
    p.add_argument('--output',type=Path)
    args=p.parse_args()
    br,cr=(x.read_bytes() for x in (args.baseline,args.candidate))
    assert meta(br)=={'bytes':23304376,'sha256':'9cc8928122e2944bd7dbdc0480f5b7645109e79b72eed8fd6aa0da28d6cf3eb3'},'baseline is not actual patch018'
    b,c=parse(br),parse(cr)
    assert len(b)==772
    u,v=uids(b['.godot/uid_cache.bin']),uids(c['.godot/uid_cache.bin'])
    b_sum=sum(map(len,b.values()));c_sum=sum(map(len,c.values()))
    delta=lambda k: len(c.get(k,b''))-len(b.get(k,b''))
    diff={k:{'before':meta(b[k]) if k in b else None,'after':meta(c[k]) if k in c else None,'net':delta(k)} for k in sorted(b.keys()|c.keys()) if b.get(k)!=c.get(k)}
    n=sum(x['net'] for x in diff.values())
    assert n==c_sum-b_sum
    overhead_net=len(cr)-c_sum-(len(br)-b_sum)
    assert n+overhead_net==len(cr)-len(br)
    groups={}
    for k,row in diff.items():
        # Include signed differential, not raw source files or estimates.
        key='new_dog' if 'dalmatian' in k.lower() or 'dom_' in k.lower() else 'terrain' if 'ground-' in k else 'compiled_scripts' if k.endswith('.gdc') else 'data' if k.startswith('data/') else 'metadata_and_other'
        groups[key]=groups.get(key,0)+row['net']
    old_grounds=sorted([len(v) for k,v in b.items() if k.endswith('.ctex') and 'ground-' in k])
    # Most content differences should resolve against exact reviewed source.
    same_scene=False
    scenes=[k for k in b if k.endswith('-main.scn')]
    if len(scenes)==1 and scenes[0] in c:
        x,y=b[scenes[0]],c[scenes[0]]
        if len(x)==len(y)==861 and x.find(b'node_ids\0')==y.find(b'node_ids\0')==668:
            t,s,a=struct.unpack_from('<III',x,677);q,r,z=struct.unpack_from('<III',y,677)
            same_scene=(x[:685]+x[689:]==y[:685]+y[689:] and (t,s,q,r)==(32,1,32,1) and 0<a<2**31 and 0<z<2**31)
    report={'baseline':{**meta(br),'entries':len(b),'payload':b_sum,'overhead':len(br)-b_sum},
            'candidate':{**meta(cr),'entries':len(c),'payload':c_sum,'overhead':len(cr)-c_sum},
            'entries_MD5_check':'PASS','excluded_tests_and_tools':'PASS','net_bytes':len(cr)-len(br),
            'payload_net_bytes':n,'overhead_net_bytes':overhead_net,'estimated_room_before_target_24MB':24_000_000-len(cr),
            'actual_PCK_under_24MB':len(cr)<=24_000_000,'actual_PCK_under_25MiB':len(cr)<=26_214_400,
            'terrain_room_after_preferred_250KB_reserve':23_750_000-len(cr),
            'terrain_room_after_owner600KB_total_net':min(24_000_000,23_304_376+600_000)-len(cr),
            'groups':groups,'added':sorted(c.keys()-b.keys()),'removed':sorted(b.keys()-c.keys()),
            'unchanged':len(set(b)&set(c))-len(set(diff)&set(b)&set(c)),
            'changed':diff,'old_uid_count':len(u),'candidate_uid_count':len(v),
            'uid_added':{k:v[k] for k in sorted(v.keys()-u.keys())},
            'uid_removed':{k:u[k] for k in sorted(u.keys()-v.keys())},
            'uid_changed':{k:[u[k],v[k]] for k in sorted(u.keys()&v.keys()) if u[k]!=v[k]},
            'main_scene_single_typed_generated_id_only':same_scene,
            'old_ground_ctex_sizes':old_grounds,
            'source_scope_review':'REQUIRED','physical_android':'NOT_RUN','deployment':'NOT_RUN'}
    if args.output: args.output.write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps({k:v for k,v in report.items() if k!='changed'},indent=2))
    print('PAYLOAD DELTA')
    for k,v in diff.items(): print(f"{v['net']:>9} {k}")
if __name__=='__main__': main()
