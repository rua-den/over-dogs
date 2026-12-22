#!/usr/bin/env python3
"""Generate the browser's Vàng Run metadata from the same exact source Godot consumes."""
import argparse
import hashlib
import json
from pathlib import Path

RUN=Path('prototypes/p0a5-04/art/run-v2')
SOURCE=RUN/'vang-battle.json'
SHEET=RUN/'vang-battle.png'
BROWSER=RUN/'vang-battle.js'


def build_vang_catalog(root):
    source=json.loads((root/SOURCE).read_text())
    facing=['down','left','right','up']
    cell=source['cellPx']
    count=source['framesPerDirection']
    if (source['id'],source['action'],source['loop'],source['asset']['file'],source['directions'])!=(
        'vang-battle','run',True,SHEET.name,facing
    ) or cell!=128 or count!=4 or len(source['frames'])!=16:
        raise ValueError('Unexpected reviewed Vàng Run identity or sheet layout.')
    sha=hashlib.sha256((root/SHEET).read_bytes()).hexdigest()
    if sha!=source['asset']['sha256']:
        raise ValueError('Vàng Run PNG does not match its reviewed metadata.')
    rows=[]
    for r,d in enumerate(facing):
        row=[]
        for c in range(count):
            frame=source['frames'][r*count+c]
            if (frame['direction'],frame['index'],frame['rect'],frame['pivot'])!=(
                d,c,[c*cell,r*cell,cell,cell],[64,119]
            ) or type(frame['ms']) is not int or frame['ms']<=0:
                raise ValueError('Invalid Vàng Run frame registration.')
            row.append({'rect':frame['rect'],'ms':frame['ms']})
        rows.append(row)
    data={'file':'art/run-v2/'+SHEET.name,'sheet':[cell*count,cell*len(facing)],'cell':cell,
          'pivot':source['frames'][0]['pivot'],'directions':facing,'rows':rows}
    return ('/* Generated from vang-battle.json; do not edit. */\n'
            +'globalThis.ODVangRun=Object.freeze('+json.dumps(data,separators=(',',':'))+');\n')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check',action='store_true')
    opts=parser.parse_args()
    root=Path(__file__).resolve().parents[1]
    dest=root/BROWSER
    data=build_vang_catalog(root)
    if opts.check:
        if dest.read_text()!=data:
            raise SystemExit('Regenerate stale Vàng Run browser metadata.')
    else:
        dest.write_text(data)
