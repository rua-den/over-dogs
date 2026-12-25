# Milo v003 static diagonal study — source candidates, HOLD runtime

All four missing directions have one actual host ImageGen attentive neutral pose (SE on predecessor branch, SW/NE/NW here). No reflection, repeat, or synthetic frame generation. Each new image is right-hand figure; left-hand figure reproduces the pinned canonical reference. Authored prompts and actual tool prompts retained. Additional supplied side views are real source crops.

| Direction | Strict ruler match | Measured body column vs master | Gross grid width × height | Visual |
|---|---:|---:|---:|---|
| SE | 99.27% | 107 vs 99 | 83×109 | Candidate; tail higher/broader |
| SW | 98.48% | 104 vs 99 | 82×104 | Candidate; slight height drift |
| NE | 99.70% | 59 vs 100 | 79×109 | Candidate; bold bands; authentic rear occlusion |
| NW | 99.70% | 109 vs 100 | 73×109 | Candidate; tail curls laterally (different from NE) |

Official current pinned Sprite Forge view readback supports new candidate orientation but specifically says generate again on all four body-column metrics. Canon quadruped E/W/S/N themselves vary substantially in both this humanoid-oriented metric and gross projected height, so this is not definitive anatomical failure; also not a license to disable warning. No accepted palette/rig/full Idle clip. Need quadruped-consistent approval on complete cast dimensions, tail, muzzle/shoulder structure, four paw supports and animation. Size-study images are off-engine fixed-nearest raw diagnostics, not final sprites. Strict output PNGs/JSON and warnings retained. No actual gameplay/gear/animation integration or claim of frame completion.

Strict readback executed by display QA using upstream 5375f7d274acc40ef20638d9bcc9777dc6eba599 with isolated memory-safe exact coarse-fit adapter (only _place_ruler); original strict second pass unchanged. Build with g++ -std=c++17 -O3 -ffp-contract=off -fPIC -shared count.cpp -o count.so; use run.py with pinned pixel_look.py view. Adapter validated equality 25/25 fixture tuples and actual SE exact original match via disk-spill implementation. Raw SHA receipts retained. Scratch-only absolute location prefix removed from JSON/log to make evidence portable; numerical values, named files and source SHA remain. No compiled library, cache or tooling installation shipped.

Native runtime remains untouched. All four diagonal single views plus legacy 4 cardinal at source, not 8-direction playable. Other 4 idle states, all gait/attack/mark/gear remain to create/accept.
