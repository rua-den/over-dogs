import os,sys,runpy
from exact import install
p=os.path.abspath(sys.argv[1]); sys.argv=sys.argv[1:];sys.path.insert(0,os.path.dirname(p))
import forge_pixelgrid as pg
install(pg)
runpy.run_path(p,run_name='__main__')
