# Xóm nhỏ · original music & feedback, v001

P0A.5 candidate. Three full loops and seven one-shot cues are in [presentation/audio](../../prototypes/p0a5-04/presentation/audio). They are project-authored, synthesized from the note and percussion score in [render.py](render.py); no recordings, external scores, samples, private reference media, third-party music or remote audio services. The Oggs, editable numerical score and SHA-256 manifest are included for Godot reuse. Art direction/hardware listening approval is open.

| Loop | Score | Encoded duration |
|---|---|---:|
| Yard | Sân gạch: a sparse picked call and mellow reed response over a low moving bass line; only a few wood knocks | 22.857 s |
| Map | Qua bờ mương: the same village palette with longer rests, a higher answering bell and a slower route rhythm | 25.263 s |
| Battle | Nhịp cả đàn: a new syncopated plucked phrase, muted skin drums and dry offbeat wood, never sped up with the simulation | 17.143 s |

| Short cue | What actually triggers it |
|---|---|
| Feed | Accepted food transaction; dry rim tap, grain shuffle, soft bowl ring. No sound for a rejected meal. |
| Equip | Accepted equip/remove; soft cloth, small latch and bright clasp. Purchase alone does not play this cue. |
| Ball | A real successful toss via the yard button **or** the ground, not any random yard click. Two decreasing bounces, then brushed roll. |
| Hit | One restrained thump/wood attack from a *damaging* log entry in either real battle loop; not walking/guarding/waiting. |
| Windup | Two pitches and a wooden pulse on the actual boss windup event, prioritized over splash/hit in the same render batch. |
| Victory / Defeat | One rising cadence or a descending breath/release at terminal battle transition. Neither triggers on retreat; draws remain neutral. |

## Runtime and motion

Both battle renderers read their existing ordered log through a per-match monotonically advancing index. No combat inputs, random numbers, tick rules, stats, saves, awards or serialized logs changed. In a busy batch: windup > splash > hit; never reschedule past cues. Hit throttle 190 ms wall-clock; boss duck window 370 ms. Local specks at **side of target** (damage) or caster (windup) last 250/400 ms; no camera shake, animation of the whole scene, white flash, duplicate ground rings or floating numbers over bars. Feed/equip sparkles last 320 ms. Reduced motion skips insertion; the existing text, warning marker, HP and ATB remain.

Activate Web Audio on a trusted player gesture only. Failed/unavailable playback remains silent; no game dependency. Seamless full-buffer loops with wrapped note tails, 140–180 ms level ramps between scenes, independent music and SFX switches and volume sliders (0–100%), and master mute (settings and an in-battle quick switch). Older saved on/off settings still apply; absent levels start at 100% of the original mix. Only user audio choices get their own local-storage key; failed storage falls back to this session. Hidden tabs suspend playback. The result screen leaves room for the terminal cue.

### Open from disk or localhost

Prefer the README's localhost URL. On a direct `file://` open the audio adapter instead tries the browser's native media player for the same packaged Ogg paths (no fetch, worker, origin workaround or browser flag). A trusted tap/key press still starts playback, and local track changes stop the previous track before trying the next. Chromium on Linux played the local files as tested. If a browser blocks local media, doesn't support Ogg or does not honor native media volume, the preview stays silent; use localhost. Keep the asset directory intact rather than copying a single HTML file. Browser storage is per origin; local-file and localhost saves/choices aren't synchronized. Web Audio (including scene level ramps) is unchanged on HTTP(S).

## Rebuild and validate

* `python tools/original-media-v1/render.py` regenerates the 3 loops and 7 cues (mono 24 kHz, Ogg Vorbis). Same installed NumPy + FFmpeg produced byte-identical outputs. The manifest's frames describe the source PCM; very short non-looping Vorbis files can have different padding in different decoders. Music uses exact full-loop endpoints.
* `node --test prototypes/p0a5-04/tests/*.test.cjs` for simulation/old-flow regressions.
* `python tools/original-media-v1/verify.py --browser /path/to/chromium --report /tmp/od-media.json` packages an explicit public allowlist, serves it locally, instruments native audio decode/source and samples the actual destination gain with an analyser. It tests the genuine first tutorial and first campaign progression at ×4, real equip/remove, persisted independent switches, one live loop after rapid scene changes, local VFX and reduced motion. The **boss** uses the real encounter/mount/ATB but a nonpersistent QA squad fixture, not a full campaign playthrough.
* `python tools/original-media-v1/verify-levels.py --browser /path/to/chromium --report /tmp/od-audio-levels.json` exercises the 320×568 touch/keyboard controls, reads actual independent Web Audio gains, checks migration/reload, and plays the packaged Oggs from a real file URL without changing browser access rules. See [level controls and local playback receipt](receipt-levels.json).
* To test reuse in Godot 4, use a scratch Godot project, copy `check-bank.gd` into its root, then run `godot --headless --audio-driver Dummy --path /path/to/scratch --script res://check-bank.gd -- "/absolute/path/to/presentation/audio"`. The probe captures actual mixed PCM for each clip. Mark only the 3 music tracks looping in Godot; audio hardware is not needed for this test.

[Linux Chromium & PCM checks](receipt-chromium.json) · [Godot 4.8 mixer receipt](receipt-godot.txt). 195,189 bytes total encoded audio; no audio requests before first gesture and only the selected theme is decoded on first use. Physical speaker/headphone mix levels, real phone gesture policies/iOS decoder support, human review and public rollout are separate, not claimed by this test.
