#!/usr/bin/env python3
"""Verify the archive or restore indexed art paths for one frozen branch snapshot.
No network, no overwrites, no checkout/ref manipulation. Python standard library.
"""
import argparse,hashlib,json,pathlib
P=pathlib.Path(__file__).resolve().parent; root=P.parents[1]
model=json.loads((P/'snapshots.json').read_text(encoding='utf-8')); rows=[json.loads(l) for l in (P/'index.jsonl').open(encoding='utf-8')]
def contents(row):
 path=root/row['stored_path']; assert path.is_file(),path
 b=path.read_bytes(); assert len(b)==row['size']; assert hashlib.sha256(b).hexdigest()==row['sha256'],path
 assert hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==row['git_blob'],path
 return b
def safe_path(out,p):
 rel=pathlib.PurePosixPath(p); assert not rel.is_absolute() and '..' not in rel.parts
 d=out.joinpath(*rel.parts); assert d.resolve().is_relative_to(out), d
 return d
p=argparse.ArgumentParser(description=__doc__); group=p.add_mutually_exclusive_group(required=True);group.add_argument('--verify',action='store_true');group.add_argument('--branch');p.add_argument('--prefix',default='');p.add_argument('--out',type=pathlib.Path); args=p.parse_args()
if args.verify:
 for row in rows:contents(row)
 print(f'Verified {len(rows)} exact indexed blobs and SHA256.')
else:
 assert args.out is not None,'--out required for --branch'; out=args.out.resolve();assert not out.is_relative_to(root),'Use an output folder outside the project checkout.'
 deltas=[i for i,r in enumerate(model['refs']) if r['branch']==args.branch];assert len(deltas)==1,'Unknown branch in snapshots.json'; i=deltas[0]
 plan={}
 for row in rows:
  for path,ref_ids in row['tip_aliases'].items():
   if i in ref_ids and path.startswith(args.prefix):
    assert path not in plan,path; plan[path]=row
 assert plan,'No indexed matches for branch/prefix'
 for path,row in sorted(plan.items()):
  dest=safe_path(out,path); assert not dest.exists(),f'Refusing overwrite: {dest}'; contents(row)
 for path,row in sorted(plan.items()):
  dest=safe_path(out,path);dest.parent.mkdir(parents=True,exist_ok=True)
  with dest.open('xb') as f:f.write(contents(row))
 print(f'Restored {len(plan)} exact source paths from {args.branch} @ {model["refs"][i]["head"]}.')
