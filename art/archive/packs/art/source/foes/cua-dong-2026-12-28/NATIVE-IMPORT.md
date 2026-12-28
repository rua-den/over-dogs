# Cua đồng isolated pinned native import, not release approval

Actual Godot 4.8.stable.official.6b1d9928d with separate XDG directories and clean import cache. Source exact derivative at `res://assets/sprites/cua-dong_idle.png`. Stock mode0 lossless, factor95, mipmaps, alpha border fix and GL compatibility matching live patch024. This is the stock local native asset probe, not patch024 selective Web release packing. The Dev lane must measure exact release delta independently.

| Check | Measured |
| --- | --- |
| Native stock CTEX bytes | 99,510 |
| CTEX SHA-256 | `2cbef5ce1c110a64cef4070c2347f740181902346c921c630a372e7a25925691` |
| ResourceLoader texture | CompressedTexture2D, 256×512, RGBA8 (5) |
| Additional mipmaps | 9 (plus base) |
| Decoded full base+chain | 699,052 bytes, SHA-256 `c9e7c7a37f04e4f13597e1d4109c29e7d30cf8c98f926416680cce56a4e8bfb6` |
| Isolated generated UID | `uid://c1ar3a8xq66ms` (verify uniqueness before runtime adoption) |

Reproduce fresh `godot --headless --editor --import` with patch024 stock PNG texture parameters. Load exact `res://assets/sprites/cua-dong_idle.png` through ResourceLoader, get_image(), hash get_data() including mips. A32 silhouette expanded by two native pixels contained all alpha≥8 in eight cels (outside all ≤2/255, not clamped). No visible clipping. The generated raw remained byte-for-byte. Runtime visual judgement on actual maps and full audited export required, not claimed by this record.
