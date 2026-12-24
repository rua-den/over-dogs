# First-fight hitch follow-up — diagnosis, no production patch

Reproduced a large first-motion/render gap on baseline `0ce6c710f0eb33b120fa6fa63c18b78fe4a66755`. The earlier one-minute report's 539.4 ms spike occurred at the first battle; these follow-up probes do not reproduce its exact value or prove a unique cause.

## Method

- Godot 4.8 official, Linux X11 1280×900 virtual display, Mesa llvmpipe software OpenGL, 360×640 game root, dummy audio, 120 FPS cap, VSync override unsupported. Separate quiet graphical window coordinated with other QA lanes; cloud scheduling variance remains.
- Two independently created sets of **empty, normalized disposable XDG data/config/cache profiles**, then a second fresh Godot process reusing each profile. Project textures were already imported; OS filesystem cache was **not** evicted. "Fresh" means fresh profile, not fresh boot/disk. After testing each profile contained Mesa shader-cache directories totaling about 2.1 MiB of XDG cache; the probe did not instrument individual shader compilations.
- Existing `game/tests/tools/setup_hitch.gd -- 1` directly constructs stage-1 formation, waits for first rendering and art visibility. Five dogs/four foes, same setup within each pair, distinct from the debug benchmark's fixed squad.
- [Additional trace](first_fight_trace.gd) enters the actual Main scene and its built-in debug benchmark with an isolated save directory. It starts the same 3-second stage-1 workload twice in each process, waits on real `RenderingServer.frame_post_draw`, and logs large gaps and before/after simulation tick/intro state. Setup wall time is measured separately; second repeats reuse process-local resources/graphics context. No modified runtime, simulated clock or fabricated frame timing.
- [Raw log](matched-0ce6c71.log), including idle variance, warnings and all traces.

## Native formation (ms)

| Pair | Profile | Idle worst | Build | First draw from begin | Art visible from begin | Worst while loading after first draw |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| A | Fresh | 88.2 | 41.8 | 1,283.6 | 1,641.9 | 176.2 |
| A | Reused, new process | 71.6 | 62.0 | 452.0 | 639.2 | 46.3 |
| B | Fresh | 15.9 | 39.6 | 1,131.0 | 1,498.0 | 184.4 |
| B | Reused, new process | 39.8 | 264.5 | 572.7 | 706.1 | 33.1 |

## Real Main debug benchmark (ms)

| Pair | Profile | Same-process repeat | Start wall | First/worst measured frame gap | Idle worst | Trace p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| A | Fresh | 0 | 614.8 | 876.5 | 36.6 | 47.7 |
| A | Fresh | 1 | 27.9 | 70.8 worst | 22.9 | 23.5 |
| A | Reused, new process | 0 | 499.9 | 194.7 | 151.1 | 85.6 |
| A | Reused, new process | 1 | 40.9 | 83.2 worst | 98.5 | 31.2 |
| B | Fresh | 0 | 660.8 | 1,412.7 | 144.0 | 98.3 |
| B | Fresh | 1 | 43.8 | 75.9 first / 241.8 worst | 201.1 | 85.0 |
| B | Reused, new process | 0 | 835.1 | 198.7 | 75.8 | 55.3 |
| B | Reused, new process | 1 | 27.3 | 192.1 | 30.7 | 50.2 |

## Findings and decision

- On both fresh profiles the largest first-run gap occurs at simulation **tick 0** during the entrance animation, before the AI/simulation begins; a combat/AI/economy patch is unsupported. Both direct and real Main paths are much faster at the first draw on a reused profile. This is consistent with cold rendering/resource/cache work (Mesa on-disk shader cache exists), rather than a reproducible 539 ms simulation step. The timing does not decompose actual shader execution, first texture upload, font/render commands, OS contention or filesystem reads. An exact single root cause for 539.4 ms remains unproven.
- The debug benchmark intentionally calls `BenchScreen._preload_all()` synchronously **before** starting its statistics. It can explain part of the additional 500–835 ms cold-process entry wall time (27–44 ms on same-process repeat), but is separate from the first visible frame gap and not the normal campaign entry. The direct stage-1 build wall was 40–42 ms in the cold profiles; normal `BattleScreen` already queues unit art for threaded loading after the initial frame. Removing benchmark precaching or moving work to an earlier screen would change the measurement or shift latency without proven production benefit.
- Warm traces still have variable gaps (and idle peaks up to 201.1 ms), including an unrelated 241.8 ms in-battle gap. No isolated avoidable runtime operation with a demonstrated fix and correctness regression was found. **No code/runtime patch.** Existing 0ce6c71 correctness baseline remains unchanged by this investigation. The exit object/resource warnings are retained, not diagnosed as a memory leak by this probe.
- This does not improve/certify the earlier 93.08% ≤33.3 ms one-minute result. Physical Windows/Android/iGPU, a 10-minute device test, late-stage FPS, and per-shader/per-resource attribution remain **NOT RUN**. On hardware, capture a cold-open and immediate reentry with frame/driver profiling before choosing a narrow optimization.

## Reproduce

Import the pinned checkout with Godot 4.8. Set a real isolated X11 display and fresh absolute XDG directories, not an owner/family profile. Run each command once with a new disposable profile and once in a separate process using that same profile. Repeat for another disposable profile; use new profiles for the two probes rather than warming one with the other.

```sh
godot --audio-driver Dummy --path game -s res://tests/tools/setup_hitch.gd -- 1
godot --audio-driver Dummy --path game -s /absolute/current/docs/qa/post60/zs/systems/hitch/first_fight_trace.gd
```
