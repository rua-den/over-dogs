# Mực · ornament and equipment on the exact adult Border Collie Idle

This is the equipment-only handoff for campaign owner **`collie`**, drawable identity **`border-collie`**. It contains ten transparent texture sheets for the actual adult `border-collie` canonical Idle: four separately registered headings (down, left, right, up), two original poses (1380 and 120 ms), 256×256 cells, (128,238) foot pivot, top-left layer origin. The [asset manifest](../../../../prototypes/p0a5-04/art/gear-collie-idle-v1/manifest.json) pins the unedited dog and all ten exported textures.

Mực is taller and has longer pasterns, tail and a feathered white bib: the side coat follows this shoulder and waist; the front coat straps flank the ruff instead of replacing the white chest; separate measured boots wrap its cuff and its visible paws. The long feathered tail occludes the split rear saddle, without the round Corgi tail gap. The rear collar follows the nape without a floating pendant. Each item uses the existing approved visual vocabulary, not alternate dog art.

Preview: [before and after for all eight poses](evidence/Muc-idle-bare-and-equipped.webp), [timed blink loop](evidence/Muc-idle-blink.webp), [small-size preview](evidence/Muc-58px-scale.webp), [numerical evidence](evidence/checks.json).

## Reproduce and integrate

```sh
PYTHONDONTWRITEBYTECODE=1 python art/source/equipment-v2/collie-idle/export.py
python art/source/equipment-v2/collie-idle/qa.py /tmp/overdogs-muc-proof --chrome=/path/to/chrome
```

The exporter uses the committed shared wearable material and brush primitives; the fitting landmarks, shape and occlusion traces are authored here. QA verified 80 native frame/item combinations (body and eye clearance, 44px pixel change, distinct from the Milo application, measured toe contact), plus 112 independent Chromium decode/composite comparisons. The Chromium art fixture verifies that intentionally failing the shoe image leaves the base and the other three layer references; only the eventual runtime integration can prove that behavior in-game. The engine should resolve the actual **`collie`** save owner rather than deriving the item array from breed/appearance; unrelated dogs and campaign guests must not inherit its items. Attach all layers to the base cell in order vest, paws, band, collar. Use nearest sampling. No source, gameplay, package or asset bank changes outside this handoff; no fitted Run, Godot playback, physical device or shared-public release implied.
