# Pointer Pop

A tiny macOS menu-bar app. Shake the mouse (or swipe the trackpad back and forth) and
your cursor zooms up big with a smooth spring animation and a ripple ring, so you can
spot it on any screen. Stop shaking and it eases back to normal size.

## Build and run

```bash
Scripts/build-app.sh --run     # builds build/Pointer Pop.app and opens it
swift test                     # runs the shake-detector tests
PointerPop --demo              # (the binary inside the .app) plays the effect once
```

Needs Xcode (or the Command Line Tools) with Swift 5.9+. macOS 13 or later.
No permissions are required: it only reads the pointer position.

## Install permanently (always running)

```bash
Scripts/build-app.sh
cp -R "build/Pointer Pop.app" /Applications/
open "/Applications/Pointer Pop.app"
```

Then click the menu-bar icon and tick **Launch at Login**. macOS may ask you to allow it
under System Settings → General → Login Items. Do this from the copy in `/Applications`,
because the login item remembers where the app lives.

## Menu-bar options

Find Cursor Now · Shake to Find Cursor (on/off) · Sensitivity (Low / Medium / High) ·
Zoom Size (3× / 5× / 8×) · Launch at Login · Quit

## How it's put together

```
mouse moves ─► MouseMonitor ─► ShakeDetector ─► CursorZoomOverlay ─► big cursor on screen
 (AppKit)       (global)        (pure logic,      (transparent window
                                 unit-tested)      + Core Animation)
```

| File | Job |
|------|-----|
| `Sources/PointerPopCore/ShakeDetector.swift` | Decides "is this a shake?" Pure logic, no AppKit. Tune `ShakeConfig`. |
| `Sources/PointerPop/CursorZoomOverlay.swift` | The window and the zoom in / hold / zoom out animation. Tune `Style`. |
| `Sources/PointerPop/CursorSprite.swift` | The vector arrow and ripple ring. Change the look here. |
| `Sources/PointerPop/MouseMonitor.swift` | System-wide pointer watcher. |
| `Sources/PointerPop/StatusMenu.swift` | Menu-bar icon and menu. |
| `Sources/PointerPop/Settings.swift` | Saved preferences. |
| `Sources/PointerPop/AppDelegate.swift` | Connects everything. |

## Easy things to change later

- **Feel of the zoom**: `CursorZoomOverlay.Style` (peak size, spring bounce, hold time, shrink time, ring on/off).
- **How easily it triggers**: the `ShakeConfig` presets (`.low`, `.medium`, `.high`): turn-arounds needed, minimum stroke length in points, time window.
- **Look**: colours, outline and shadow in `CursorSprite`.
- **Ideas**: a hotkey to trigger it, a spotlight/dim-the-screen effect, using the real system cursor image, per-display behaviour.
