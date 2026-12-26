"""Numeric timing diagnostics only. Pixel changes are not proof of smoothness or anatomy."""
import sys,json
from PIL import Image
import numpy as np
def compare(p, size):
    im=Image.open(p).convert("RGBA")
    assert im.height==256 and im.width%256==0
    cells=[np.array(im.crop((i*256,0,(i+1)*256,256)).resize((size,size),Image.Resampling.NEAREST)) for i in range(im.width//256)]
    for a in cells: a[a[:,:,3]==0]=0
    seq=list(zip(cells,cells[1:]+cells[:1]))
    return {"cell_size":size,
            "visible_rgba_changes":[int(np.any(a!=b,axis=2).sum()) for a,b in seq],
            "alpha_gt127_silhouette_changes":[int(((a[:,:,3]>127)!=(b[:,:,3]>127)).sum()) for a,b in seq]}
for p in sys.argv[1:]:
    print(json.dumps({"source":p,"diagnostic":[compare(p,s) for s in (256,48,32)]}))
