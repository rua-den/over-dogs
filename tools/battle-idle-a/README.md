# 4-direction canine Idle source pack A

Prototype art candidate, not owner art or device approval. All characters in this pack are **allies/roster references**, not enemies. Exact base for reference art: rua-den/over-dogs main `7c5224f5e38b68718973f3d2de20f9e6dea75289` (tree `1e612bcd3de3975cf87b631373799c5100d86a13`).

| Export ID | Identity |
|---|---|
| vang-battle | Young Vietnamese yellow village puppy Vàng, short limbs, red collar/tag, cream-tipped curled tail; neither adult cỏ nor Na |
| beagle | Tricolor Beagle, white muzzle and white tail tip |
| cardigan | Blue-merle adult Cardigan, white blaze, tail; **not brindle Milo** |
| chihuahua | Chocolate/tan Chihuahua with large upright ears |
| dalmatian | Black-spotted ivory Dalmatian |
| samoyed | White cream Samoyed |

## Making and reproducing the files

The two poses of each direction are genuinely separately drawn by the built-in ChatGPT ImageGen from the existing, approved, public-to-the-project artwork. See `sources.json` for prompts, the precise reference file/commit, sampling bounds, and source registration. No photos used. In two Samoyed submissions, the first delivered its profile facing right for **both** side rows. Its left profile was separately redrawn from the original reference: the accepted left and right are independent drawings, not digital mirrors.

`frames/<identity>/<direction>-{rest,release}.png` are the editable, transparent, isolated, normalized pixel-art sources at game size. The export uses no online generation and does not modify the source drawings. Blue-merle Cardigan has four extra static registration offsets on the second exposure, because the initial low-tail bounding centroid moved with the tail rather than the limb. This aligns two genuinely different poses; motion is not simulated by translating a still.

Run from any directory with Python 3, Pillow, NumPy and SciPy:

    python tools/battle-idle-a/build.py

Outputs are relative to this repository: `prototypes/p0a5-04/art/battle-idle-v1/<id>.png`. Each is transparent 256×512 (2 columns, 4 rows; 128×128 cells) and keeps a common support pivot (64,119) in every cell. For native Godot, use nearest filtering, no mipmaps for fixed-size pixel display, and region = [128*c,128*r,128,128]. AnimatedSprite2D can use the shared local ground origin plus explicit per-frame duration. Normalize the offset for node origin depending on the centered setting. Pack content is 2D and does not require Three.js.

Rows in order: down, left, right, up; columns: rest, release. Front/side blink is 1180/150 ms; back tail relaxed 640/420 ms. Two-frame loop, no attack or other events. These are battle Idle assets, not walk/bite/mark animations. None of the individual sources is an external copyrighted character. Wardrobe layers and physical performance are not claimed.

`export-qa.json` records each source checksum, both exposure rectangles/timings, anatomically tracked support paw at both exposures, and byte hash of the export. Checks cover completely contained alpha, nonduplicate exposures and support registration; the common pivot is **not** the evidence for footing. `six-roster-preview.png` shows all real exports at 64px/cell. At a 48px board cell the maximum measured motion of a supported paw across the 24 pairs is under 0.3px. Human phone playtest and owner art sign-off remain separate.
