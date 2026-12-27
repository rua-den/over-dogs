# P056 · Restore first-battle startup on Web

Version: **27.12.2026-patch016**. Baseline: `dcf8813933af1986593d8d67c3b3ce1b0dac28a3`.

Godot's Web JavaScript bridge can represent the operating-system reduced-motion setting as an integer; the Board now normalizes integer and boolean inputs in one place. The OS setting continues to govern contact VFX. A separate late progress callback from the official engine now safely ignores a removed startup panel. No changes to Map, card parenting, combat, imports, art, save data, rewards or progression.

Preview evidence: [official Web QA run 51960717803](https://github.com/rua-den/over-dogs/actions/runs/51960717803), source `abd182330f04b724cd0db60d8dcde7c50088fd06`; release touch/mouse × two motion preferences and official debug mouse × two preferences completed real M1, Mực reward and return to Yard. Controls reproduced the old behavior. The packaging-only callback fix was qualified separately on `da02740f358633cc2dea4a4a457c3b5379d26f28`. The release workflow checks **this exact source**, plays the fixed game, produces untouched deployable exports, and preserves photographs of the actual compositor and hashes. Hardware Android is not implied by hosted touch. Source merge, release and live qualification are separate gates.
