# Pointer Pop

**Lost your mouse cursor? Shake your mouse and it pops out.**

Pointer Pop is a small, free Mac app that helps you find your cursor. Give your mouse a
quick shake (or wiggle your finger back and forth on the trackpad) and the cursor springs up
big, with a ripple ring around it, so you can spot it right away. Stop shaking and it shrinks
back to normal.

It was made for people with **more than one screen**, where the cursor can disappear onto a
display you aren't looking at.

- Works on every display you have connected
- Lives in the menu bar, with no Dock icon and no windows in your way
- You choose how big it gets (3×, 5× or 8×) and how easily a shake triggers it
- Free, open source, no account, no tracking, no internet connection used

## Install

### Option 1: Download the app (easiest)

1. **[Download PointerPop-1.0-macOS-arm64.zip](https://github.com/TheIbrarBashir/pointer-pop/raw/main/releases/PointerPop-1.0-macOS-arm64.zip)**
2. Double-click the zip to unpack it, then drag **Pointer Pop** into your **Applications** folder.
3. Open it. A small cursor icon appears in your menu bar. Now shake your mouse!

> **macOS will show a warning the first time.** It says Pointer Pop "can't be opened" or
> "can't be verified". That's because Apple charges a yearly fee to approve apps, and this
> free project hasn't paid it. The code is all here, so you can read it or build it yourself
> (Option 2). To open it anyway:
>
> 1. Try to open Pointer Pop once, then click **Done** on the warning.
> 2. Open **System Settings → Privacy & Security**, scroll down to the Security section,
>    and click **Open Anyway** next to Pointer Pop.
>
> Or, if you like Terminal, one command does the same thing:
> `xattr -dr com.apple.quarantine "/Applications/Pointer Pop.app"`

The download is built for **Apple Silicon Macs** (M1 and newer) running macOS 13 or later.
On an Intel Mac, use Option 2.

### Option 2: Build it yourself

You need Xcode or the Command Line Tools (`xcode-select --install`). Then, in Terminal:

```bash
git clone https://github.com/TheIbrarBashir/pointer-pop.git
cd pointer-pop
Scripts/build-app.sh
cp -R "build/Pointer Pop.app" /Applications/
open "/Applications/Pointer Pop.app"
```

An app you build on your own Mac doesn't trigger the warning above.

### Keep it running all the time

Click the Pointer Pop icon in the menu bar and tick **Launch at Login**. Do this from the copy
in your Applications folder, because macOS remembers where the app lives. macOS may ask you to
allow it under *System Settings → General → Login Items*.

## How to use it

Just shake the mouse. Move it quickly left and right (or up and down) a few times.
The cursor pops up; keep shaking and it stays; stop and it shrinks back.

Click the menu-bar icon for the options:

| Menu item | What it does |
|-----------|--------------|
| **Find Cursor Now** | Plays the effect once, without shaking. Good for trying out the zoom size. |
| **Shake to Find Cursor** | Turns the whole thing on or off. |
| **Sensitivity** | **Low** needs a big, deliberate shake. **Medium** is the default. **High** reacts to small, quick wiggles. |
| **Zoom Size** | How big the cursor gets: Normal (3×), Large (5×, default) or Huge (8×). |
| **Launch at Login** | Starts Pointer Pop whenever you log in. |
| **Quit Pointer Pop** | Closes it. |

**Not popping up?** Make sure *Shake to Find Cursor* is ticked, and try **Sensitivity → High**.
**Popping up by accident?** Try **Sensitivity → Low**.

## Privacy

Pointer Pop only looks at *where the pointer is* so it can tell when you're shaking it. It
doesn't record your screen, keys or clicks, needs no special permissions, and never connects to
the internet. It's all in this repository, so you can check.

## Doesn't macOS already do this?

Yes, partly. macOS has a built-in "shake to locate" setting (*System Settings → Accessibility →
Display → Pointer*) that briefly enlarges the cursor. Pointer Pop is for when you want
something more obvious, such as a bigger zoom and a ripple ring, or when you want to tweak how
it behaves.

## For developers

Pointer Pop is a small Swift package with no dependencies. It is set up for macOS 13 or newer,
and has been developed and tested on macOS 27 (Apple Silicon) only.

```bash
swift test                  # run the shake-detector tests
Scripts/build-app.sh --run  # build and open the app
"/Applications/Pointer Pop.app/Contents/MacOS/PointerPop" --demo   # play the effect once
```

### How it works

```
mouse moves ─► MouseMonitor ─► ShakeDetector ─► CursorZoomOverlay ─► big cursor on screen
 (AppKit)       (global)        (pure logic,      (transparent window
                                 unit-tested)      + Core Animation)
```

1. `MouseMonitor` watches pointer movement across the whole system.
2. `ShakeDetector` counts quick direction changes. A shake is several turn-arounds, each
   longer than a minimum distance, inside a short time window. This part has no AppKit code and
   is covered by unit tests.
3. `CursorZoomOverlay` shows a small see-through, click-through window that follows the cursor
   and draws a vector arrow in it, which springs up, holds while you shake, then eases back down.

| File | Job |
|------|-----|
| `Sources/PointerPopCore/ShakeDetector.swift` | Decides "is this a shake?" Tune `ShakeConfig`. |
| `Sources/PointerPop/CursorZoomOverlay.swift` | The window and the zoom in / hold / zoom out animation. Tune `Style`. |
| `Sources/PointerPop/CursorSprite.swift` | The vector arrow and ripple ring. Change the look here. |
| `Sources/PointerPop/MouseMonitor.swift` | System-wide pointer watcher. |
| `Sources/PointerPop/StatusMenu.swift` | Menu-bar icon and menu. |
| `Sources/PointerPop/Settings.swift` | Saved preferences. |
| `Sources/PointerPop/AppDelegate.swift` | Connects everything. |
| `Scripts/build-app.sh` | Builds the `.app` bundle. |

### Easy things to change

- **How the zoom feels:** `CursorZoomOverlay.Style` (peak size, spring bounce, hold time, shrink time, ring on/off).
- **How easily it triggers:** the `ShakeConfig` presets `.low`, `.medium` and `.high`.
- **How it looks:** colours, outline and shadow in `CursorSprite`.

### Ideas for contributions

- A keyboard shortcut to trigger the effect
- A "spotlight" that dims the rest of the screen
- Using the real system cursor image instead of the drawn arrow
- A universal build (Intel + Apple Silicon) and a notarized release
- Other languages for the menu

Pull requests and issues are welcome.

## License

[MIT](LICENSE): free to use, change and share.
