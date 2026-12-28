import copy, json, pathlib, importlib.util, tempfile, sys
src=pathlib.Path(sys.argv[1]).absolute()
spec=importlib.util.spec_from_file_location('lossless',src);m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
root=pathlib.Path(sys.argv[2]).absolute()
original=json.loads(m.MANIFEST.read_text());rows=m.validate_manifest(root,original);assert len(rows)==300
out=[]
def reject(label,fun):
    try:fun()
    except (ValueError,KeyError,TypeError,OSError) as e:out.append({'case':label,'rejected':True,'message':str(e)})
    else:raise AssertionError(label+' unexpectedly accepted')
for name,change in [
 ('lossy-selected', lambda v: next(r for r in v['rows'] if r['mode']==1).__setitem__('selected',True)),
 ('excluded-selected',lambda v:next(r for r in v['rows'] if not r['exported']).__setitem__('selected',True)),
 ('wrong-mode',lambda v:v['rows'][0].__setitem__('mode',1)),
 ('duplicate-row',lambda v:v['rows'].__setitem__(1,copy.deepcopy(v['rows'][0]))),
 ('bad-schema',lambda v:v.__setitem__('schema',2)),
 ('bad-pin',lambda v:v.__setitem__('engine_sha256','0'*64)),
 ('bad-path-traversal',lambda v:v['rows'][0].__setitem__('path','.godot/imported/../escape.ctex')),
 ('bad-source-traversal',lambda v:v['rows'][0].__setitem__('source','res://../escape.png')),
 ('wrong-count',lambda v:v['rows'].pop()),
 ('not-sorted',lambda v:v['rows'].reverse()),
]:
 r=copy.deepcopy(original);change(r);reject(name,lambda:m.validate_manifest(root,r))
before={r['path']:'old' for r in rows};after=before.copy()
reject('unchanged-cache',lambda:m.validate_cache_delta(rows,before,after))
after=before.copy();after[next(r['path'] for r in rows if r['mode']==1)]='new'
reject('lossy-cache-drift',lambda:m.validate_cache_delta(rows,before,after))
after=before.copy();after[next(r['path'] for r in rows if not r['exported'])]='new'
reject('excluded-cache-drift',lambda:m.validate_cache_delta(rows,before,after))
after=before.copy();after.pop(next(iter(after)))
reject('missing-cache',lambda:m.validate_cache_delta(rows,before,after))
after=before.copy();after[next(r['path'] for r in rows if r['selected'])]='new'
assert len(m.validate_cache_delta(rows,before,after))==1
with tempfile.TemporaryDirectory(prefix='advisor-p024-path-',dir='/tmp') as d:
 t=pathlib.Path(d);valid=t/'target';valid.mkdir();alias=t/'alias';alias.symlink_to(valid,target_is_directory=True)
 reject('symlink-work-ancestor',lambda:m.prepare(root,alias/'new','godot'));assert not (valid/'new').exists()
 reject('noncanonical-work',lambda:m.prepare(root,t/'ghost'/'..'/'new','godot'));assert not (t/'new').exists() and not (t/'ghost').exists()
 reject('existing-work-dir',lambda:m.prepare(root,valid,'godot'))
 reject('source-child-work',lambda:m.prepare(root,root/'never-write','godot'));assert not (root/'never-write').exists()
 reject('source-ancestor-work',lambda:m.prepare(root,root.parent,'godot'))
 # Test temporary plugin cleanup on deliberate interruption, using copied private project config only.
 q=t/'copy';q.mkdir();cfg=b'[application]\nconfig/name="Test"\n';(q/'project.godot').write_bytes(cfg)
 try:
  with m.temporary_plugin(q,cfg,['res://assets/one.png']):
   assert (q/'addons'/m.PLUGIN_NAME/'plugin.cfg').is_file()
   assert (q/'project.godot').read_bytes()!=cfg
   raise KeyboardInterrupt
 except KeyboardInterrupt:
  assert (q/'project.godot').read_bytes()==cfg and not (q/'addons').exists()
  out.append({'case':'temporary-plugin-interrupt-restores','rejected':True,'message':'config exact, own addon removed'})
print(json.dumps({'actual_manifest_rows':len(rows),'case_count':len(out),'cases':out},indent=2))
