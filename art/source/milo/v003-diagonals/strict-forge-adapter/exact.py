"""Adapter for _place_ruler only. Same ordered search and Float32 color-distance sum.
Strict second-stage fit and remaining Forge code stay byte-identical.
"""
import numpy as np, ctypes as ct
from pathlib import Path
from functools import partial
L=ct.CDLL(str(Path(__file__).with_name('count.so')))
p=ct.c_void_p
L.best_count.argtypes=[p,p,p,p,ct.c_int,ct.c_int64,ct.c_int,ct.c_float,p]
L.best_count.restype=None
ptr=lambda a:ct.c_void_p(a.ctypes.data)
def place(rgb,ruler,sizes,shifts,at,*,equal_threshold):
    j,i=np.nonzero(ruler[...,3]>0)
    colors=np.ascontiguousarray(ruler[j,i,:3],dtype=np.uint8)
    high,wide=rgb.shape[:2]
    spots={}
    for c in sizes:
        xs=np.clip((shifts[:,None]+at[0]*c+(np.arange(ruler.shape[1])+0.5)*c).astype(np.int64),2,wide-3)
        ys=np.clip((shifts[:,None]+at[1]*c+(np.arange(ruler.shape[0])+0.5)*c).astype(np.int64),2,high-3)
        spots[c]=(ys,xs)
    x0,x1=min(int(xs.min()) for _,xs in spots.values()),max(int(xs.max()) for _,xs in spots.values())+1
    y0,y1=min(int(ys.min()) for ys,_ in spots.values()),max(int(ys.max()) for ys,_ in spots.values())+1
    mean=np.zeros((y1-y0,x1-x0,3),dtype=np.float32)
    for dy in (-2,0,2):
        for dx in (-2,0,2): mean+=rgb[y0+dy:y1+dy,x0+dx:x1+dx]
    mean/=9.0
    best=(-1,float(sizes[0]),0.0,0.0)
    for c,(ys,xs) in spots.items():
        xx=np.ascontiguousarray(xs[:,i]-x0,dtype=np.int64)
        yy=np.ascontiguousarray(ys[:,j]-y0,dtype=np.int64)
        out=np.empty(3,dtype=np.int32)
        L.best_count(ptr(mean),ptr(xx),ptr(yy),ptr(colors),mean.shape[1],len(j),len(shifts),equal_threshold,ptr(out))
        n,x,y=map(int,out)
        if n>best[0]: best=(n,float(c),float(shifts[x]),float(shifts[y]))
    return best
def install(pg):
    pg._place_ruler=partial(place,equal_threshold=pg.EQUAL)
