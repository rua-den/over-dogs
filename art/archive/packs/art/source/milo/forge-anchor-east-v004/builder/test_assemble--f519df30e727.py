"""Technical fixtures only. Synthetic test rectangles are not Milo art or deliverables."""
from copy import deepcopy
import json
from pathlib import Path
import tempfile
import unittest
from PIL import Image, ImageDraw, ImageOps
import assemble as mod

HERE=Path(__file__).resolve().parent
import os
SRC=Path(os.getenv("MILO_V002_RUN",HERE/"run.png"))

class TestLocked(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.canon,cls.allref=mod.pinned(SRC)
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.dir=Path(self.tmp.name)
        self.cfg=self.dir/"study.json"
        self.out=self.dir/"out"
    def tearDown(self): self.tmp.cleanup()
    def inputs(self,ims,i="0",direction="E"):
        block=[]
        for n,im in enumerate(ims):
            p=self.dir/f"fixture{n}.png"; im.save(p)
            block.append(dict(file=p.name,authored_from="synthetic test only",file_sha256=mod.digest(p.read_bytes())))
        self.cfg.write_text(json.dumps({"direction":direction,"intervals":{i:block}}))
    def fail(self,msg):
        with self.assertRaisesRegex(ValueError,msg):mod.assemble(SRC,self.cfg)
    def different(self,n):
        im=Image.new("RGBA",(256,256));ImageDraw.Draw(im).rectangle((20,30,80+n,100),fill=(10+n,20,30,255));return im
    def test_empty_intervals_hold_original(self):
        self.inputs([]);m=mod.run(SRC,self.cfg,self.out)
        self.assertEqual([r["pixel_sha256"] for r in m["frames"]],mod.ANCHORS)
        self.assertEqual([r["duration_ms"] for r in m["frames"]],[100]*4)
    def test_two_insert_only_first_interval(self):
        self.inputs([self.different(1),self.different(2)])
        m=mod.run(SRC,self.cfg,self.out)
        self.assertEqual([r["start_ms"] for r in m["frames"]],[0,33,67,100,200,300])
        self.assertEqual([r["kind"] for r in m["frames"]],["anchor","inbetween","inbetween","anchor","anchor","anchor"])
        with Image.open(self.out/"atlas.png") as im:mod.checksheet(im,m)
        for speed in (1,4):
            total=0
            with Image.open(self.out/f"ab-{speed}x-duration.gif") as gif:
                for n in range(gif.n_frames):
                    gif.seek(n); total+=gif.info['duration']
            self.assertEqual(total,400*speed)
    def test_one_insert_in_last_interval(self):
        self.inputs([self.different(1)],i="3")
        _,_,m=mod.assemble(SRC,self.cfg)
        self.assertEqual([r["duration_ms"] for r in m["frames"]],[100,100,100,50,50])
    def test_midpoint_in_every_interval_round_trip(self):
        for idx in range(4):
            with self.subTest(interval=idx):
                self.inputs([self.different(idx+1)],i=str(idx))
                out=self.dir/f"midpoint{idx}"
                m=mod.run(SRC,self.cfg,out)
                self.assertEqual([r["start_ms"] for r in m["frames"]],
                                 sorted([0,100,200,300,idx*100+50]))
                self.assertEqual([(r["start_ms"],r["pixel_sha256"]) for r in m["frames"] if r["kind"]=="anchor"],
                                 list(zip(range(0,400,100),mod.ANCHORS)))
                self.assertEqual(m["frames"][idx]["duration_ms"],50)
                self.assertEqual(m["frames"][idx+1]["duration_ms"],50)
                self.assertEqual(m["frames"][idx+1]["anchor_index"],idx)
                with Image.open(out/"atlas.png") as im:
                    self.assertEqual(im.size,(1280,256))
                    mod.checksheet(im,m)
                for speed in (1,4):
                    with Image.open(out/f"ab-{speed}x-duration.gif") as gif:
                        self.assertEqual(gif.n_frames,5)
                        times=[]
                        for n in range(gif.n_frames):
                            gif.seek(n);times.append(gif.info["duration"])
                        self.assertEqual(times,[r["duration_ms"]*speed for r in m["frames"]])
    def test_mixed_midpoint_thirds_hold_wrap(self):
        refs=[]
        for n in range(4):
            p=self.dir/f"mixed{n}.png"
            self.different(n+1).save(p)
            refs.append(dict(file=p.name,authored_from="synthetic test only",file_sha256=mod.digest(p.read_bytes())))
        self.cfg.write_text(json.dumps({"direction":"E","intervals":{"0":refs[:1],"1":refs[1:3],"3":refs[3:]}}))
        m=mod.run(SRC,self.cfg,self.out)
        self.assertEqual([r["start_ms"] for r in m["frames"]],[0,50,100,133,167,200,300,350])
        self.assertEqual([r["duration_ms"] for r in m["frames"]],[50,50,33,34,33,100,50,50])
        self.assertEqual([(r["start_ms"],r["pixel_sha256"]) for r in m["frames"] if r["kind"]=="anchor"],
                         list(zip(range(0,400,100),mod.ANCHORS)))
    def test_shifted_midpoint_rejected(self):
        self.inputs([self.different(1)])
        m=mod.run(SRC,self.cfg,self.out)
        m["frames"][0]["duration_ms"]-=1
        m["frames"][1]["start_ms"]-=1
        m["frames"][1]["duration_ms"]+=1
        with Image.open(self.out/"atlas.png") as im:
            with self.assertRaisesRegex(ValueError,"timeline"):
                mod.checksheet(im,m)
    def test_source_sheet_other_direction_is_not_new(self):
        self.inputs([self.allref[0]]); self.fail("duplicate")
    def test_no_wrong_direction(self):
        self.inputs([],direction="W");self.fail("E/intervals")
    def test_no_fifth_interval(self):
        self.inputs([],i="4");self.fail("invalid interval")
    def test_no_three_inbetweens(self):
        self.inputs([self.different(n) for n in range(3)]);self.fail("0..2")
    def test_no_mirrored_insert(self):
        a=self.different(2);self.inputs([a,ImageOps.mirror(a)]);self.fail("mirror")
    def test_no_shifted_duplicate(self):
        a=self.different(1);b=Image.new("RGBA",a.size);b.paste(a,(2,3));self.inputs([a,b]);self.fail("duplicate")
    def test_missing_hash(self):
        self.inputs([self.different(1)])
        s=json.loads(self.cfg.read_text());del s["intervals"]["0"][0]["file_sha256"];self.cfg.write_text(json.dumps(s))
        self.fail("provenance")
    def test_missing_file(self):
        self.inputs([self.different(1)]);(self.dir/"fixture0.png").unlink()
        self.fail("missing or changed")
    def test_changed_anchor(self):
        self.inputs([]);m=mod.run(SRC,self.cfg,self.out)
        with Image.open(self.out/"atlas.png") as im:
            im.putpixel((120,120),(1,2,3,255))
            m["frames"][0]["pixel_sha256"]=mod.digest(im.crop((0,0,256,256)).tobytes())
            with self.assertRaisesRegex(ValueError,"anchor identity"):mod.checksheet(im,m)
    def test_shifted_inbetween_with_same_cycle_length(self):
        self.inputs([self.different(1),self.different(2)]);m=mod.run(SRC,self.cfg,self.out)
        m["frames"][0]["duration_ms"]-=1; m["frames"][1]["start_ms"]-=1; m["frames"][1]["duration_ms"]+=1
        with Image.open(self.out/"atlas.png") as im:
            with self.assertRaisesRegex(ValueError,"timeline"):mod.checksheet(im,m)
    def test_changed_pivot(self):
        self.inputs([]);m=mod.run(SRC,self.cfg,self.out)
        m["pivot"]=[120,240]
        with Image.open(self.out/"atlas.png") as im:
            with self.assertRaisesRegex(ValueError,"contract"):mod.checksheet(im,m)
    def test_changed_source(self):
        self.inputs([]);p=self.dir/"wrong.png";p.write_bytes(b"not source")
        with self.assertRaisesRegex(ValueError,"pinned"):mod.assemble(p,self.cfg)
    def test_tampered_duration(self):
        self.inputs([]);m=mod.run(SRC,self.cfg,self.out)
        with Image.open(self.out/"atlas.png") as im:
            m["frames"][0]["duration_ms"]=99
            with self.assertRaisesRegex(ValueError,"timeline"):mod.checksheet(im,m)
    def test_clipped_frame(self):
        im=self.different(1);im.putpixel((0,100),(1,2,3,255));self.inputs([im]);self.fail("edge-touch")
    def test_no_overwriting(self):
        self.inputs([]);self.out.mkdir()
        with self.assertRaises(FileExistsError):mod.run(SRC,self.cfg,self.out)

if __name__=="__main__":unittest.main()
