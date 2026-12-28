"""Use an on-disk NumPy stack instead of a second 4+ GB simultaneous heap copy for Sprite Forge pixelgrid's unmodified lattice scorer. No change to pixel values or algorithm."""
import os,sys,runpy,numpy as np,tempfile
script=os.path.abspath(sys.argv[1]); sys.argv=sys.argv[1:]; sys.path.insert(0,os.path.dirname(script))
original=np.stack
def stack(seq,*args,**kwargs):
 if isinstance(seq,list) and len(seq)>256 and isinstance(seq[0],np.ndarray) and seq[0].dtype==np.bool_ and seq[0].size*len(seq)>500000000 and not args and not kwargs:
  out=np.memmap(tempfile.TemporaryFile(dir=os.getcwd()),dtype=np.bool_,mode='w+',shape=(len(seq),*seq[0].shape))
  for j,arr in enumerate(seq):
   out[j]=arr
   if j%128==127: out.flush()
  out.flush()
  return out
 return original(seq,*args,**kwargs)
np.stack=stack
runpy.run_path(script,run_name='__main__')
