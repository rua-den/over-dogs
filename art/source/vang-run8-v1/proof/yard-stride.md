# Real yard travel and limits of paw-contact evidence

**Disposition: native locomotion control PASS; production gait HOLD.** This is not a screenshot of game playback, an injected candidate, a contact/physics pass, a device framerate test, or an outfit-fit test.

On Linux Godot 4.8.stable.official.6b1d9928d, an isolated checkout of game commit `4e78b4025c83dd4dd95958d374777ef8655afdae` ran the shipped YardDog and its real sprite view. The exact game tree was `5d31e9e5f8438353c40faaf636110aea609ee176`; the same tree is remotely reproducible from published commit `b9cedd991917b0e3f2bfb37dc4abb7ac6d348002`, as independently verified by the OC. Source identity: YardDog Git blob `1a767f03ff21018be30ba2bd8d4c90615f74ef16`, DogView `2e0b8557cbffa042a900491d26d490864f0711f5`. The bare juvenile Vàng moved **12.24 game px over 12 × 30ms** in each of eight input headings, at 34 px/s, in a **100px** yard slot. The old clip remains four-direction, four frames. The 48px HTML sample is a separate inspection scale, not the yard's rendered slot. A deterministic headless trace alone cannot establish foot planting.

* [Probe](yard_stride_probe.gd), [raw native trace](yard-stride-native.log), [source-half landmark extractor](measure_contact_proxy.py), [continuous-coordinate evidence](yard-contact-proxy.json).
* Actual source-pixel detail, 2× nearest, all 12 poses: [front](s-paw-grid.png), [rear](n-paw-grid.png), [new diagonal SE trial](se-paw-grid.png). These are inspection crops, **not renders from the yard**.
* Front, poses 3→4: both lowest half-silhouette points stay at y118 in consecutive frames. The paws appear side-by-side, not a readable alternating hold. Rear, poses 8/9: mirrored-looking paired contacts (115/115, 118/118) versus the distinct left lift on pose 7 (107/113). These Y positions do not identify which anatomical foot is planted. They localize why the front/rear motion is still on HOLD. The extractor reports both source and nominal world-relative coordinates without modifying any frame.
* Next acceptance: identify real L/R fore/hind plants using newly authored phases, check seam and travel in a graphical copy of the actual yard with 8-heading integration, record at 1× (and with gear), and have independent QC review. Maintain the live four-direction resource until the result passes. This WIP authoring source is not deployment.

## Reproduce without changing an existing checkout

Substitute the requested frozen game commit in a new checkout. From the project root, using an empty temporary stage with a copy of the tracked `game/`:
```sh
git archive b9cedd991917b0e3f2bfb37dc4abb7ac6d348002 game | tar -x -C "$EMPTY_STAGE"
cp art/source/vang-run8-v1/proof/yard_stride_probe.gd "$EMPTY_STAGE/game/tests/vang_stride_probe.gd"
godot --headless --path "$EMPTY_STAGE/game" --editor --import
godot --headless --path "$EMPTY_STAGE/game" --script res://tests/vang_stride_probe.gd
python3 art/source/vang-run8-v1/proof/measure_contact_proxy.py
```
