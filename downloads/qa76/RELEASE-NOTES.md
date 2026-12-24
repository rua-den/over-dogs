# OverDogs QA76 • Android debug • TEST ONLY

Owner-authorized test build from public source [902e8d4459525d061f22b6c29ea81cbb021f1992](https://github.com/rua-den/over-dogs/commit/902e8d4459525d061f22b6c29ea81cbb021f1992). This is a debug **prerelease**, not production, a stability claim, rights clearance, or a human-playtest result.

- APK: `OverDogs-QA76-902e8d4-arm64-debug.apk`
- Size: 42,059,459 bytes
- SHA-256: `bce59981ba8f8d8001165b6f9a15aa6ccbd2fa0f7253543b0e8cee352065adfb`
- Engine: Godot 4.8-stable, official Android template; Android build tools 36.1.0; ARM64-v8a, min API 24, target API 36.
- Package: `com.example.overdogs.qa76`, label `OverDogs QA 76`. This test app has a separate application ID from `com.example.overdogs`; it does not replace the old app or use its local save. No player saves or signing key are bundled. Debug key only; do not treat as production signing or uninstall another package to install.
- Campaign: exact 76 native stages from that commit (ends Vườn bào tử). Stage 77/78 are not included.

## Verified build checks

Official headless export exited 0. APK ZIP integrity, APK signature v2/v3, 16 KiB alignment check, arm64-only native libraries, debuggable manifest, launcher alias, and six packaged data JSON files against source all passed. No declared app permissions. Android installation/launch/touch/FPS on the device: **NOT RUN**.

Manifest/package caveats detected by static inspection: two template providers resolve to the same package-scoped fileprovider authority; aapt2 reports a missing themed-icon XML resource. They were not confirmed to cause a launch failure; test on Android before relying on this APK. Art/placeholders and asset-rights status remain as recorded in the public source's rights ledger.

This branch exists solely to produce the approved QA76 downloadable artifact. **Do not merge the delivery branch into main.** No game source or production release was modified. Use the final GitHub prerelease APK rather than individual transport parts.
