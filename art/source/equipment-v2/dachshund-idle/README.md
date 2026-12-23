# Lạp Xưởng · fitted adult Dachshund Idle

This sibling wardrobe fits the campaign-owned **Lạp Xưởng** only: `saveOwner: dachshund`, actual canonical `identity: dachshund`, Classic owned roster index **13** (the session caller still verifies actual inventory). It is not a generic rule to put these items on lookalikes or creatures with the same silhouette. The original canonical PNG remains byte-for-byte unchanged in this patch. The exact release base is [Over Dogs V15](https://github.com/rua-den/over-dogs/commit/602f047c89caaa7cd144adc62d2fc10d60cf972f), equivalent local base `c10a012d`, tree `e6883f9e99c23bfd71aec61d5473cafb9aec22a8`.

Ten translucent item atlases, 128×128 cells, two real poses (1060 ms attentive and 160 ms blink), directions down, left, right, up; origin (0,0), matching feet pivot (64,119). The narrow jacket follows an elongated torso without reaching the floor. Low forelimb cuffs and separately measured feet leave appropriate clearance; the floppy ears cover the collar or scarf where they should and the up-facing tail masks the back panel. Each item is a separate layer; none paints over the face or redraws the breed. Draw the exact current cell in order vest, paws, band, collar with nearest filtering. Preserve the original timing and dog visibility when an equipment image is missing; never substitute an unrelated item or dog.

- [All eight authored frames, bare and two four-slot outfits](evidence/Lap-Xuong-Idle-before-after.webp)
- [Same exact outfit comparisons at 44×44](evidence/Lap-Xuong-44px.webp)
- [Timed loop](evidence/Lap-Xuong-Idle-cycle.webp)
- [80 geometry, face, native alpha, distinct silhouette and small-scale differences](evidence/art-checks.json)

## Rebuild and verify

```sh
PYTHONDONTWRITEBYTECODE=1 python art/source/equipment-v2/dachshund-idle/export.py
PYTHONDONTWRITEBYTECODE=1 python art/source/equipment-v2/dachshund-idle/qa.py /tmp/lap-xuong-art
PYTHONDONTWRITEBYTECODE=1 python art/source/equipment-v2/dachshund-idle/native.py /tmp/lap-xuong-godot --godot /path/to/godot --evidence /tmp/lap-xuong-proof
```

The native test initializes a temporary stand-alone Godot project with the unchanged shared wardrobe node, exact PNGs and standalone actor structure; no proposed edits to game systems or packaging. It imports 11 SpriteFrames banks, checks all 88 native regions and 112 RGBA compositing cases against Pillow (max observed channel drift **1/255**), and observes the **full native loop 0 → 1 → 0** with fitted layers for each direction. It excludes six incompatible contexts, tests a missing layer and unequip, and exercises four preview controls. [Godot verdict](evidence/godot-idle-proof.json) · [frame evidence](evidence/Lap-Xuong-native-Godot.webp). This is Linux headless Godot proof of the local asset boundary, not a GPU screenshot, a playable Godot release, hardware test or proof the HTML prototype routes inventory to Lạp Xưởng. No fitted Run, production/shared or deployment edits are in this slice.
