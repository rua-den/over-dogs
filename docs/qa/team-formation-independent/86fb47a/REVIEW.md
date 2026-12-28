# Independent GO: Yard formation board

Exact product source `86fb47a21ae67ddc8419bd21de39d2c918aec15d`; game tree `b278ec2eb9f2d06cda430abd9a04b72a1a73b01d`. Evidence-only branch; do not merge this QA branch as product.

![Actual 320×568 Vietnamese browser framebuffer, earned M68 synthetic test profile](formation-320-vi.png)

## Verdicts
- **Native: PASS.** [Detailed evidence](native.json): genuine first-time M1 playthrough and canonical earned M68 fixture, five small/large/desktop routes, 547 assertions; disk/refusal/conflict/map gates 175; separate explicitly synthetic two-owned late fixture 64. Reusing same setup before/after Team cancel, blocked positions not silently persisted, guests not saved as owned.
- **History: PASS.** 91 maps + Tower and Weekly record-on/off: 186 battle traces, 21,236 ticks; all 121,393 bytes match old main; SHA256 `adaaa5065bfecc34f85ef681b311ad639af8098e71e4215e935c920f60ae7b1d`.
- **Hosted browser: PASS 3/3.** [GitHub Actions](https://github.com/rua-den/over-dogs/actions/runs/52270600890), Chromium with real WebGL2/SwiftShader; normal official Godot package, not an HTML recreation. 320 VI touch, 412 EN touch, desktop 1024×768 EN mouse. Each bot uses real screen taps/clicks and drags from a portrait, confirms the same move by two taps, swaps occupied tiles, replaces one of five in place, saves, reloads, returns to the real M69 battle, moves from the expected cell and proves the same dog moved by one slot after Team → Back. Per context 28 inputs, 12 untouched framebuffer PNGs and two strict engine-initiated full GETs. No runtime, network or console error. [Direct machine-readable receipts](web-summary.json).
- **Delivery proof:** [OC official producer](https://github.com/rua-den/over-dogs/actions/runs/52270531187) archive 18040815271, 34,067,599 bytes ZIP SHA256 `7d40c89159818186ad45273b2ad3d84645aad3b395cfce9a01ed44301b292d5d`; game PCK 23,232,052 bytes, SHA256 `b8a8fc74fd02e63d0b41f2812ef4ea485e39df30bd728fdd01fc4bc6d8e96936`. All six browser transfers independently hash to those PCK bytes.
- **Not claimed here:** post-deploy public URL verification is separate. Physical Android hardware, specific GPU frame rates and human usability/retention NOT_RUN.

Full CI artifacts: [320 VI](https://github.com/rua-den/over-dogs/actions/runs/52270600890/artifacts/18040252724) · [412 EN](https://github.com/rua-den/over-dogs/actions/runs/52270600890/artifacts/18038454030) · [Desktop](https://github.com/rua-den/over-dogs/actions/runs/52270600890/artifacts/18039059524). The screenshot is from a QA fixture with a custom dog name, not private player data.
