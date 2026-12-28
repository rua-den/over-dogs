# Isolated asset import, not product approval

Actual pinned `4.8.stable.official.6b1d9928d`, clean Godot cache and XDG scratch directories. Imported the exact derivative from this branch at `res://assets/sprites/chau-chau_idle.png`, using patch020's unmodified GL compatibility settings and `textures/webp_compression/lossless_compression_factor=95.0`. Texture mode 0 (lossless), generate mipmaps, alpha border fix enabled, preserves the same filtering/rendering as the live sprite import. Import parameter section matches `ran-nuoc_idle.png.import` in game main `ee4cf4ec`. No asset-size reduction or PNG edits to hit budget.

| Evidence | Measured result |
| --- | --- |
| Physical CTEX | 97,976 bytes |
| CTEX SHA-256 | `f33b7e724a3160994005cf691661e2fdde9a31439958cc467a1db32f79381cc9` |
| ResourceLoader texture | CompressedTexture2D, 256×512, format RGBA8 (5) |
| Additional mip levels | 9, plus base |
| Decoded RGBA base + mips | 699,052 bytes, SHA-256 `1d664851595f23d73bab74e88a17677ecc163ff8a86eab8b537a2482b7be77bf` |

Reproduce by fresh headless editor import of the listed path with the above settings, then `load("res://assets/sprites/chau-chau_idle.png").get_image()` and SHA-256 of `get_data()`. For the atlas, the outer two-pixel dilation around the alpha≥32 mask contains every pixel with alpha≥8. Beyond that mask the maximum alpha is 2 or 3 (out of 255) in each of the eight cells; exact source alpha is not clamped. No visible/hard clipping, extracted alpha≥32 per-cel Y maximum is 119 or 120 exclusive. There are eight distinct authored cels and no exact left/right mirror pair. The raw original is preserved byte-for-byte.

HOLD the product until measured exact PCK delta, actual native visual review on game maps and independent QA. This is an isolated actual importer probe, no game framebuffer or complete asset-pack verdict.
