# Original prototype opponents, v1

All six encounter silhouettes are non-canine and independent from the dog roster. Built-in ImageGen was used to originate **one transparent two-pose, four-facing master per character**, without owner photos or third-party image inputs. These are prototype materials pending owner visual review, not a P0G production-art signoff.

## Art direction / prompts

Shared generation brief: one transparent portrait sheet, TWO columns and FOUR rows. Same subject, scale and elevated camera; down toward viewer, left profile, right profile, up/back in order. First column alert, second column an anatomically appropriate breath/ruffle/twitch on the same supports. All extremities in cell, no text, labels, grid, cast shadow or effects outside the individual. Crisp, readable RPG pixel clusters, warm countryside palette, upper-left light, friendly small-scale shapes.

| ID | Identifying features / requested secondary motion |
| --- | --- |
| rat | Grey-brown barn rat: pink round ears, pointed pink snout and long bare tail. Nose/whisker twitch. |
| beetle | Deep teal-black rhinoceros beetle, forked horn, orange wing-case stripe, six legs, antenna/wing twitch. |
| crow | Charcoal crow with blue wing tips, grey beak and two feet; wing ruffle. |
| bog-toad | Squat speckled moss toad: raised golden eyes, orange throat, splayed feet. Inflated throat. |
| wisp | Non-animal floating cyan foxfire, amber lights inside a dark leaf-shaped seed husk. Flowing twin tips. No grounded contact claim. |
| root-guardian | Large, broad enchanted banyan stump with a carved gold-lit face, emerald shoots, heavy root arms and feet. No fur, muzzle or dog silhouette. Crown/shoulder movement. |

## Reproduction

Source masters here are lossless RGBA WebP working masters downsampled from original generator outputs. `provenance.json` contains original and retained master SHA-256. `python art/source/battle-foes-v1/export.py` re-exports runtime PNGs and the art QA manifest; `--preview board.png` makes a labelled validation board. `--raw-dir <folder>` is only needed when creating replacement masters. Requirements: Pillow, NumPy, SciPy.

The PNG and JSON are engine-neutral. Each frame is 128×128 with pivot (64,119); nearest filter; 480/420ms loop; down, left, right, up rows; no attack/hit/damage events. Keep battle timing in gameplay. Fight FX, hurt/knock-out and teleport are not implied by these Idle files. The retained seated/standing silhouettes are not flipped.

The packer cleans stray isolated matte, crops the authored poses, scales each species coherently, and locks its grounded lower support region across both frames. Actual output sizes are normalised as a pair per direction (not a per-frame oscillating bounding box). Tiny-scale change counters are sampled at 48px; static stars/eye colors or merely distinct bytes cannot validate four facings, which must be visually inspected. Browser, native Godot, platform/manual QA and owner approval must be reported separately.
