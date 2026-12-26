# Yard run → idle, 26.12.2026-patch001

**Scope:** presentation of ordinary wander arrivals in the Yard. The dog's heading at the end of a run is the heading of its idle animation while it pauses. Tricks still explicitly choose their own look. No new sprite, no claimed eight-direction support, no change to battle, save, rewards, equipment, wandering destination, dwell duration or RNG sequence.

**Reproduce:** run OverDogs in Godot 4.8. At Home, watch a dog walk away from the camera. Before this change it always turns down, left or right on the first idle frame; after this change it stops facing up, then may turn when starting its next walk or performing a trick.

**Native regression:** `godot4 --headless --path game --script res://tests/test_yard_arrival_facing.gd` after asset import. This uses the real YardDog movement and DogView draw plan and verifies nonempty authored idle atlas cells for every cardinal for every playable dog.

| Godot 4.8 stable 6b1d9928d | Unexpected turns | Assertions passed |
|---|---:|---:|
| Original main c755ac9, deterministic seed 713 | 36 of 48 arrivals | 289 of 397 |
| Candidate with continuity at natural stops | 0 of 48 arrivals | 397 of 397 |

The seeded example counts are controlled regressions, not a measurement of how frequently all players encounter the problem. The regression also checks rest duration and the following RNG value, and that the original scripted stand still chooses exactly the same audience-facing pose. Native headless verifies behavior and texture selection, not phone performance or a framebuffer screenshot.
