# Contributing to Strata

Build with `./Scripts/build.sh` and run `./Scripts/check.sh` before submitting a change. Include the macOS and Xcode versions in bug reports. A seed, palette, effect list and reproduction steps are especially useful for rendering issues.

## Project map

- `Landscape.swift` defines scene data, palettes, presets and terrain. Keep the seed deterministic. Preserve existing Codable values or migrate stored scenes when changing the schema.
- `Atmosphere.swift` draws effects in normalized time. Match scene state at phase 0 and 1, use stable particle IDs and keep drawing independent of wall-clock time.
- `Export.swift` shares the preview renderer. Movie frames cover the half-open interval from 0 to 1 to avoid repeating the first frame at the join.
- `Session.swift` owns local storage, undo history and exports. `Studio.swift` and `Inspector.swift` provide the interface.

## Verification

The standalone test runner checks all six presets for repeatability, movement and persistence. It renders all five still sizes, verifies movie timing and dimensions, and cancels an export over an existing file. Run `STRATA_SAMPLES="$PWD/Docs" ./Scripts/check.sh` to regenerate the README images after intentional artwork changes.

For UI changes check the minimum window size, portrait output, Reduce Motion, scrubbing, undo and redo, focus mode and the save dialog. Test desktop changes only on a display you intend to change. Keep build products, user settings and private files out of pull requests.
