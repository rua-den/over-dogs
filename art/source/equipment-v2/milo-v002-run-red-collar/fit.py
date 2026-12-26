#!/usr/bin/env python3
"""Source-only Milo v002 red collar fitting. Never changes body pixels or animation."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
import sys, importlib.util, hashlib, json
import numpy as np
from scipy.ndimage import distance_transform_edt
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location("approved_idle_brush", HERE/"source/milo-idle/export.py")
pri=importlib.util.module_from_spec(spec);spec.loader.exec_module(pri)
S=256
DIRS=("down","left","right","up")
PIVOT=(128,238)
RUN_SHA="22defb5a60603b496adc946fc3161bd1c66e47969f82485ac91534f8ba6ba47d"
IDLE_SHA="6e9a80f5af6680b110c81120a7a73a4c1a0f705d07c3e7a1af2e70291d51b991"
MASTER_SHA="dbc6290c495dc983947142878cc8aada5eb3207041a71f8bbbb57580f39b3028"
MASTER_BLOB="e747860cd805229e9afea27c1a76da2a9a64dec9"
FITS={
"down":[
{"neck":[(40,76),(49,82),(60,85),(72,82),(80,76)],"protect":[(0,0),(128,0),(128,70),(83,72),(78,74),(72,78),(66,81),(59,81),(53,80),(46,76),(40,73),(0,70)],"front_paws":[[(37,94),(42,91),(49,91),(54,94),(55,101),(51,106),(38,106),(35,101)]]},
{"neck":[(40,81),(49,86),(60,90),(72,86),(81,81)],"protect":[(0,0),(128,0),(128,75),(84,77),(78,79),(73,83),(66,86),(59,86),(53,85),(46,81),(40,78),(0,75)],"front_paws":[]},
{"neck":[(39,76),(48,82),(60,85),(71,81),(80,76)],"protect":[(0,0),(128,0),(128,70),(84,72),(78,74),(72,78),(66,81),(59,81),(53,80),(46,76),(40,73),(0,70)],"front_paws":[[(70,91),(75,89),(81,90),(84,94),(83,101),(78,106),(72,106),(67,102),(66,97)]]},
{"neck":[(39,85),(49,90),(60,94),(72,90),(81,84)],"protect":[(0,0),(128,0),(128,79),(84,81),(78,83),(72,87),(66,90),(59,91),(53,89),(46,85),(40,82),(0,79)],"front_paws":[[(38,102),(42,99),(49,100),(54,104),(55,111),(50,116),(39,115),(36,108)],[(68,101),(74,99),(79,101),(82,106),(80,114),(71,117),(65,112),(64,106)]]}
],
"left":[
{"collar":[(34,82),(54,73),(59,79),(37,93)],"protect":[(0,0),(128,0),(128,67),(59,67),(56,71),(52,75),(49,79),(44,81),(39,84),(32,87),(0,88)],"front_paws":[[(19,100),(35,93),(40,94),(37,102),(31,108),(18,110)]]},
{"collar":[(34,80),(54,71),(60,78),(38,92)],"protect":[(0,0),(128,0),(128,65),(59,65),(56,70),(52,73),(49,77),(44,79),(39,83),(32,85),(0,86)],"front_paws":[[(20,101),(26,95),(31,94),(35,98),(33,105),(26,110),(18,109)]]},
{"collar":[(35,81),(55,72),(60,78),(38,93)],"protect":[(0,0),(128,0),(128,65),(60,66),(57,70),(53,74),(50,78),(45,80),(39,83),(32,86),(0,86)],"front_paws":[]},
{"collar":[(34,81),(55,73),(60,79),(38,94)],"protect":[(0,0),(128,0),(128,66),(60,67),(57,70),(53,74),(50,78),(45,80),(39,84),(32,86),(0,87)],"front_paws":[]}
],
"right":[
{"collar":[(73,73),(95,84),(93,94),(69,80)],"protect":[(0,0),(128,0),(128,85),(105,86),(101,85),(96,83),(91,82),(86,79),(80,76),(75,73),(69,70),(0,68)],"front_paws":[[(92,94),(102,95),(115,101),(116,105),(112,109),(101,109),(91,105),(87,99)]]},
{"collar":[(74,72),(95,83),(92,93),(70,79)],"protect":[(0,0),(128,0),(128,84),(105,84),(101,83),(96,81),(91,80),(86,77),(80,74),(75,71),(69,69),(0,67)],"front_paws":[[(91,96),(99,95),(104,98),(109,102),(109,106),(102,110),(92,106),(86,102)]]},
{"collar":[(74,71),(96,82),(93,94),(70,79)],"protect":[(0,0),(128,0),(128,84),(105,84),(101,83),(97,81),(92,80),(87,77),(81,74),(75,71),(68,68),(0,66)],"front_paws":[]},
{"collar":[(75,72),(96,84),(93,96),(71,80)],"protect":[(0,0),(128,0),(128,85),(105,86),(101,85),(97,83),(92,81),(87,78),(81,75),(76,72),(70,69),(0,68)],"front_paws":[]}
],
"up":[
{"neck":[(44,57),(53,60),(64,61),(74,60),(82,57)],"protect":[(0,0),(128,0),(128,54),(84,54),(76,57),(65,58),(53,57),(44,54),(0,54)],"front_paws":[]},
{"neck":[(44,59),(53,62),(64,63),(74,62),(82,59)],"protect":[(0,0),(128,0),(128,56),(84,56),(76,59),(65,60),(53,59),(44,56),(0,56)],"front_paws":[]},
{"neck":[(43,57),(53,60),(63,61),(74,60),(82,57)],"protect":[(0,0),(128,0),(128,54),(84,54),(76,57),(65,58),(53,57),(44,54),(0,54)],"front_paws":[]},
{"neck":[(43,64),(52,67),(63,69),(75,67),(83,64)],"protect":[(0,0),(128,0),(128,61),(84,61),(76,64),(64,66),(53,64),(44,61),(0,61)],"front_paws":[]}
]}
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def pixel_sha(i):return hashlib.sha256(i.tobytes()).hexdigest()
def protect_mask(fit):
    m=Image.new("1",(S,S));d=ImageDraw.Draw(m)
    for poly in [fit["protect"],*fit["front_paws"]]:
        d.polygon([(round(x*2),round(y*2)) for x,y in poly],fill=1)
    return np.asarray(m,dtype=bool)
def paint(dog,face,fit):
    if face in ("down","up"):
        layer=pri.cardinal("red-collar","collar",face,{**fit,"offset":[0,0]})
    else:
        mat=pri.art.source_item("red-collar")
        if face=="left":mat=ImageOps.mirror(mat)
        layer=pri.side_fit(mat,fit["collar"])
    a=np.array(layer,copy=True)
    body=np.asarray(dog.getchannel("A"))>=48
    dist=distance_transform_edt(~body)
    alpha=np.rint(a[:,:,3]*np.clip(2.0-dist,0,1))
    alpha[protect_mask(fit)]=0
    alpha[alpha<24]=0
    a[:,:,3]=alpha.astype(np.uint8)
    a[a[:,:,3]==0,:3]=0
    return Image.fromarray(a)
def nearest44_frame(i,face):
    # Approximate the actual project down=.82 scale around native pivot; native sampling
    # with NEAREST is the literal source sample (no synthetic animation).
    sc=.82 if face=="down" else 1.
    n=round(44*sc)
    t=i.resize((n,n),Image.Resampling.NEAREST)
    m=Image.new("RGBA",(44,44))
    x=round((44-n)*PIVOT[0]/256);y=round((44-n)*PIVOT[1]/256)
    m.alpha_composite(t,(x,y));return m
def main():
    assert len(sys.argv)==3,"usage: python -B fit.py path/to/milo_run.png output-directory"
    bodyp=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
    assert sha(bodyp)==RUN_SHA and sha(HERE/"source/fitted-master.png")==MASTER_SHA
    body=Image.open(bodyp).convert("RGBA");assert body.size==(1024,1024)
    atlas=Image.new("RGBA",body.size);records=[]
    # Native 1:1 before/after per row. 8 columns: paired frame 0..3.
    proof=Image.new("RGB",(S*8,4*(S+24)),(192,184,170));label=ImageDraw.Draw(proof)
    small=Image.new("RGB",(4*(44*2+6),4*64+24),(192,184,170));lab=ImageDraw.Draw(small)
    for r,face in enumerate(DIRS):
        for f in range(4):
            x,y=f*S,r*S
            dog=body.crop((x,y,x+S,y+S));fit=FITS[face][f];layer=paint(dog,face,fit)
            a=np.asarray(layer);alpha=a[:,:,3];blocked=protect_mask(fit)
            assert not np.any(alpha[blocked]),("occlusion",face,f)
            assert np.any(alpha)
            b=np.asarray(dog);dist=distance_transform_edt(b[:,:,3]<48);assert (dist[alpha>0]<2.0).all()
            atlas.paste(layer,(x,y))
            worn=Image.alpha_composite(dog,layer)
            w=np.asarray(worn)
            mask=alpha>0
            assert np.array_equal(w[~mask],b[~mask])
            assert np.array_equal(w[blocked],b[blocked])
            # Removal means exact original atlas cell, not recovery from composited pixels.
            worn_small=nearest44_frame(worn,face);dog_small=nearest44_frame(dog,face)
            nsmall=(np.asarray(worn_small)!=np.asarray(dog_small)).any(2)
            assert nsmall.any(),("invisible at 44",face,f)
            row=r*(S+24);xx=f*2*S
            proof.paste(dog,(xx,row+24),dog);proof.paste(worn,(xx+S,row+24),worn)
            label.text((xx+5,row+4),f"{face} {f} before",fill="black");label.text((xx+S+5,row+4),f"{face} {f} after",fill="black")
            sx=f*94;sy=r*64+24
            small.paste(dog_small,(sx,sy),dog_small);small.paste(worn_small,(sx+44,sy),worn_small);lab.text((sx,sy-14),f"{face} {f}",fill="black")
            records.append({"face":face,"frame":f,"rect":[x,y,S,S],"pivot":list(PIVOT),"ms":100,"dogRGBA":pixel_sha(dog),"layerRGBA":pixel_sha(layer),"alpha_bbox":list(layer.getchannel("A").getbbox()),"alpha_nonzero":int(mask.sum()),"changed_native":int((w!=b).any(2).sum()),"changed_44":int(nsmall.sum()),"protected_overlap":0,"fur_distance_max_px":float(dist[mask].max()),"outside_layer_rgb_changes":0})
    assert len({p["layerRGBA"] for p in records})==16
    atlas.save(out/"red-collar.png",optimize=True)
    proof.save(out/"proof-native-1x.png",optimize=True)
    small.save(out/"proof-nearest44.png",optimize=True)
    (out/"landmarks.json").write_text(json.dumps(FITS,indent=2)+"\n")
    manifest={"identity":"milo","item":"red-collar","slot":"collar","action":"run","directionOrder":list(DIRS),"framesPerDirection":4,"atlas":[1024,1024],"cell":[256,256],"pivot":list(PIVOT),"attachmentOrigin":[0,0],"frameMs":[100]*4,"facingScale":{"down":.82},"filter":"nearest","runtimeOrigin":"existing body frame only; no independent garment timer","bodySHA256":RUN_SHA,"bodyGitBlob":"85eec06b","sourceMaterial":{"masterSHA256":MASTER_SHA,"masterGitBlob":MASTER_BLOB,"approvedIdleAtlasSHA256":IDLE_SHA,"sourceExtract":"source/export.py source_item('red-collar') (crop x1512..2172,y0..724, remove_back)","frontRear":"source/milo-idle/export.py cardinal red-collar, matching approved idle color and pendant","side":"source/milo-idle/export.py side_fit original red material, mirrored ONLY for directional projection"},"alpha":"all source-only projected collar; per-pose protect polygons exact, body distance <2px. No dog pixels rewritten.","atlasSHA256":sha(out/"red-collar.png"),"sourceScriptSHA256":sha(Path(__file__)),"frames":records,"limits":"asset-only, composites are proof images not Godot framebuffer; no gameplay/native integration, no generated motion, no other item or pose; actual runtime QA pending"}
    (out/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
    print(json.dumps({"atlasSHA256":manifest["atlasSHA256"],"frames":len(records),"minimum_changed44":min(p["changed_44"] for p in records),"alpha_bbox": [p["alpha_bbox"] for p in records]},indent=2))
if __name__=="__main__":main()
