"""Stage original art into an isolated QA copy only; execute in a CI checkout or scratch.
No playable roster/save edit. Input hashes and output materialization are explicit.
"""
from pathlib import Path
from hashlib import sha256, md5
import re, json, sys
root, game, out = map(lambda x: Path(x).resolve(), sys.argv[1:4])
out.mkdir(parents=True, exist_ok=True)
rows = [
 ("prototypes/p0a5-04/art/roster-v003/dalmatian-v2.webp", "assets/portraits/dalmatian.webp", "assets/portraits/milo.webp", 2622, "68612cdd8563ad9f2ca47846485e413d20703399206e365acc0ed63ac8a69cfc"),
 ("prototypes/p0a5-04/art/battle-idle-v1/dalmatian.png", "assets/sprites/dalmatian_idle.png", "assets/sprites/phu-quoc_idle.png", 25437, "b3758b8eb1a9caaec1bba465a6f50b1e5153e0272974b37d201df363a3563cdc"),
 ("prototypes/p0a5-04/art/run-v2/dalmatian.png", "assets/sprites/dalmatian_run.png", "assets/sprites/phu-quoc_run.png", 173239, "3d27d2e97285f9f3ec0b09b90c467172e00bb83e6774896cd649f50315e75b3d"),
 ("prototypes/p0a5-04/art/run-v2/dalmatian.json", "assets/sprites/dalmatian_run.json", None, 4406, "015545caeb756f86445d18deb2a28e712b02c2c759676d411b6a6847585c7f7b")]
report={}
for src, target, basis, size, sha in rows:
    b=(root/src).read_bytes()
    assert len(b)==size and sha256(b).hexdigest()==sha,src
    dest=game/target
    assert not dest.exists(), f"preflight only on clean patch018 without integrated {target}"
    dest.write_bytes(b)
    report[target]={"source":src,"bytes":len(b),"sha256":sha}
    if not basis: continue
    # Keep the real game art-type's import recipe (not a speculative engine default).
    old=(game/(basis+".import")).read_text()
    new=old.replace("res://"+basis,"res://"+target)
    def compiled(p):return Path(p).name+"-"+md5(("res://"+p).encode()).hexdigest()+".ctex"
    oldct,newct=compiled(basis),compiled(target)
    assert oldct in new
    new=new.replace(oldct,newct)
    new=re.sub(r'(?m)^uid="uid://[^"]+"\n',"",new)
    (game/(target+".import")).write_text(new)
    assert new.split("[params]\n",1)[1]==old.split("[params]\n",1)[1]
    report[target]["recipe_from"]=basis+".import"
    report[target]["expected_ctex"]=".godot/imported/"+newct
(out/"source.json").write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")
