# Strata

Make a mountain landscape, animate the sky and export a looping film or a still wallpaper. Built for macOS in SwiftUI, Core Graphics and AVFoundation. All rendering runs locally.

![Polar lights over a lake](Docs/Polar%20lights.png)

## Run it

Requires macOS 14 or newer and Xcode 16 or newer for development. No packages, accounts or API keys are needed.

Open `Strata.xcodeproj`, choose **Strata → My Mac**, and press **⌘R**. For a local release build, run these commands from the project directory.

```sh
./Scripts/build.sh
open dist/Strata.app
```

If your active developer directory points to Command Line Tools, set `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` for the current shell first. Local builds use ad hoc signing. Public binary distribution requires separate signing and notarization.

## Make your first loop

1. Select **Polar lights** in Scenes. Try **Shuffle** to change the terrain while keeping the palette and effects.
2. Open **Design** to adjust the seven colors, ridge count, skyline, sun and halo. Keep the seed to reproduce the terrain.
3. In **Motion**, choose a 2–30 second duration. Mix aurora, meteors, clouds, birds, moving ridges, sun, stars, mist and ripples. Add snow, rain, petals, embers or fireflies.
4. Choose **Camera → Pan across landscape**. Click A or B to pause on a keyframe and edit its zoom and focal point. Playback eases from A to B and back.
5. Press **⌘S** to keep a local copy. Press **⌘E** to export. The preview pauses so you can save the exact frame.

| Golden hour | First snow | Hanami |
| --- | --- | --- |
| ![Sunset](Docs/Golden%20hour.png) | ![Snow](Docs/First%20snow.png) | ![Petals](Docs/Hanami.png) |

| Monsoon | Firefly bay |
| --- | --- |
| ![Rain](Docs/Monsoon.png) | ![Fireflies](Docs/Firefly%20bay.png) |

## Output

- **PNG** captures the selected frame at 25%, 50% or full resolution. Desktop is 3840 × 2160, laptop 3840 × 2400, ultrawide 5120 × 2160, phone 2160 × 3840 and square 3000 × 3000.
- **MP4** renders one full silent H.264 loop from frame zero at 24, 30 or 60 fps. Choose a long edge from 1280 to 3840 pixels. Encoding availability and speed depend on the Mac. Start at 1280 for a quick proof. Enable repeat in your player.
- **Set current frame as wallpaper** applies a static PNG after confirmation. The exported movie plays in a video player. Strata keeps wallpaper files under `~/Library/Application Support/Strata/Wallpapers` so they remain available after quitting.

## Shortcuts and privacy

⌘R shuffles, ⌘Z undoes, ⇧⌘Z redoes, ⌘S saves a scene and ⌘E opens export. Double-click the landscape for focus mode. Escape exits focus mode. Open Settings with ⌘, to change autoplay, preview rate and background playback. Reduce Motion starts playback paused.

The current scene, personal library and preferences are stored in local user defaults under `local.strata.studio`. No telemetry or network access. Saved scenes are local to this Mac. Export files are independent of the scene library.

See [Contributing](CONTRIBUTING.md) for renderer conventions and tests. Released under the [MIT License](LICENSE).
