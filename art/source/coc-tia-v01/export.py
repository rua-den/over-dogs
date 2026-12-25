"""Export an authored RGBA sprite sheet, never synthesize new poses."""
import hashlib
import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
MASTER = HERE / "imagegen-master.png"
OUTPUT = ROOT / "game/assets/sprites/coc-tia_idle.png"
NORMAL = ROOT / "game/assets/sprites/bog-toad_idle.png"
CELL = 128
PIVOT = (64, 119)
TARGET_WIDTH = 94
ROWS = ["down", "left", "right", "up"]

def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def main():
    src = Image.open(MASTER).convert("RGBA")
    w, h = src.size
    normal = Image.open(NORMAL).convert("RGBA")
    sheet = Image.new("RGBA", (2*CELL, 4*CELL))
    frames = []
    for j, direction in enumerate(ROWS):
        cut = [src.crop((round(i*w/2),round(j*h/4),round((i+1)*w/2),round((j+1)*h/4))) for i in range(2)]
        boxes = [img.getchannel("A").point(lambda v: 255 if v >= 64 else 0).getbbox() for img in cut]
        assert all(boxes)
        # Both breaths in a row share ONE scale; a puffed throat is never auto-normalized away.
        factor = min(TARGET_WIDTH/max(box[2]-box[0] for box in boxes), 84/max(box[3]-box[1] for box in boxes))
        for i, (img, box) in enumerate(zip(cut,boxes)):
            crop = img.crop(box)
            size = tuple(max(1, round(v*factor)) for v in crop.size)
            # Premultiply during downsampling to avoid color fringes on alpha boundaries.
            chip = crop.convert("RGBa").resize(size,Image.Resampling.LANCZOS).convert("RGBA")
            a = chip.getchannel("A").point(lambda v: 0 if v < 64 else 255)
            chip.putalpha(a)
            chip = chip.crop(chip.getchannel("A").getbbox())
            size = chip.size
            # Alpha bbox bottom is exclusive; last solid row should be y=119.
            x, y = PIVOT[0]-size[0]//2, PIVOT[1]+1-size[1]
            sheet.alpha_composite(chip,(i*CELL+x,j*CELL+y))
            frames.append({"direction":direction,"frame":i,"source_bbox_in_cell":box,"size_px":size,"offset_px":[x,y]})
    sheet.save(OUTPUT,optimize=True)
    # Private-review contact sheet: each row is one direction. Left pair is the normal toad,
    # right pair the boss at its 1.7x board scale. These are atlas crops, NOT a gameplay screenshot.
    contact = Image.new("RGB",(4*90,4*75),(46,53,47))
    for row in range(4):
        for col in range(4):
            i = col%2
            src_sheet = normal if col < 2 else sheet
            tile = src_sheet.crop((i*CELL,row*CELL,(i+1)*CELL,(row+1)*CELL))
            n = 52 if col < 2 else round(52*1.7)
            tile = tile.resize((n,n),Image.Resampling.LANCZOS)
            contact.paste(tile,(col*90 + (90-n)//2, row*75 + 70-round(PIVOT[1]/CELL*n)),tile)
    contact.save(HERE/"board-scale-comparison.png",optimize=True)
    data={"asset":"coc-tia","source":"imagegen-master.png","source_sha256":digest(MASTER),"source_size":[w,h],"output":"game/assets/sprites/coc-tia_idle.png","output_sha256":digest(OUTPUT),"alpha":"RGBA, hard silhouette","cell":CELL,"pivot":PIVOT,"frames_per_row":2,"frame_ms":[480,420],"directions":ROWS,"frames":frames,"review":"Private playtest candidate; not a public release or owner acceptance."}
    (HERE/"manifest.json").write_text(json.dumps(data,indent=2)+"\n")

if __name__ == "__main__":
    main()
