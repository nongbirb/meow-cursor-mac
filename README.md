# Meow Cursor for macOS

A tiny 3D desktop pet that chases your mouse pointer and does whatever it likes when you stop — rebuilt natively for **macOS 13+** using **Swift, Metal, AppKit, and SwiftUI**.

แมวและตัวละคร 3 มิติตัวเล็กที่วิ่งไล่เมาส์ของคุณ และทำอะไรตามใจตัวเองเมื่อคุณหยุด สำหรับ **macOS (Apple Silicon & Intel)**

![Meow Cursor demo](docs/demo.gif)

## Features

- **Real-time Metal 3D cel-shaded renderer** — supersampled crease lines, crisp white sticker rim, optional warm-brown ink outline, and soft blurred floor shadow at 60 fps on Retina displays.
- **7 playable 3D characters**:
  - **Cat** (10 preset coats + custom fur/markings/eyes colour mixer + white bib & socks)
  - **Chiikawa**, **Hachiware**, **Usagi** (with *U-una-na* idle dance & voice)
  - **Nyaoha**, **Rowlet**, and **Ditto** (Pokopia style, with live Transform gimmick into any checked character while keeping Ditto's `•‿•` face!)
- **5 interactive toys** — Yarn ball (click & drag to throw!), wind-up Mouse, Butterfly, cardboard Box (jumps in & peeks out), and Cushion.
- **Expressive reactions & sounds** — chases your cursor, taps on clicks, rolls on scroll wheel, purrs on gentle mouse shakes, gets dizzy on hard shakes, meows when you adjust macOS volume, and naps when you're away.
- **Laser dot pointer** — optional floating red laser dot overlay tracking your cursor.
- **Menu bar app + live 3D Settings window** — bilingual **Thai / English** UI, 30-pose previewer with 8-way compass and frame scrubber, fullscreen auto-hide, Launch at Login, and **Control+Option+M** (`⌃⌥M`) global show/hide shortcut.
- **Privacy-first** — never logs keystrokes (only checks idle time since last key event) and makes zero network connections.

![Ten cat coats](docs/coats.png)

## Download & Install

1. Download `MeowCursor-macOS.dmg` (or `MeowCursor-macOS.zip`) from the **Releases** or **Actions** tab.
2. Drag **Meow Cursor.app** to your **Applications** folder and open it.
3. Because the app is ad-hoc signed, on first launch macOS Gatekeeper may ask for confirmation: right-click **Meow Cursor.app** → **Open** (or allow it in **System Settings → Privacy & Security**).
4. No **Input Monitoring** or **Accessibility** permission is required — mouse clicks, scroll wheel, cursor movement, and idle detection all work out of the box.

## Build from Source (macOS 13+, Swift 5.9+)

```bash
# Run unit tests
swift test

# Run directly
swift run

# Build MeowCursor.app + MeowCursor-macOS.dmg
./scripts/build_app.sh

# Build universal binary (Apple Silicon + Intel)
UNIVERSAL=1 ./scripts/build_app.sh
```

## Architecture

| Path | Description |
| --- | --- |
| `Sources/MeowCursorCore/Body.swift` | Loads raw-DEFLATE `CAT3` 3D character `.bin` rigs, skeletal skinning, and Ditto `•‿•` head raycast mesh |
| `Sources/MeowCursorCore/Motion.swift` | Pose blending, spring-damped head look and tail sway |
| `Sources/MeowCursorCore/Brain.swift` | Autonomous state machine (chase, toys, shake detection, naps, zoomies, dance) |
| `Sources/MeowCursorCore/MetalRenderer.swift` | 4-pass Metal GPU pipeline (supersampled skinning, floor shadow, Gaussian blur, sticker rim + creases) |
| `Sources/MeowCursorCore/ToysRenderer.swift` | CoreGraphics vector renderer for all 5 toys |
| `Sources/MeowCursorCore/FxRenderer.swift` | CoreGraphics FX (hearts, Zs, stars, paw ticks, sneeze, Ditto sparkle poof) |
| `Sources/MeowCursorCore/OverlayController.swift` | Transparent click-through floating `NSWindow`s, global input monitors, `⌃⌥M` hotkey, fullscreen detection |
| `Sources/MeowCursorCore/SettingsView.swift` | SwiftUI Settings window with live interactive 3D stage |
| `Sources/MeowCursorCore/Voice.swift` | `voice.bin` WAV bank loader and `AVAudioPlayer` playback |
| `Sources/MeowCursorCore/VolumeWatch.swift` | CoreAudio output volume/mute watcher |
| `Sources/MeowCursorCore/LaserPointer.swift` | Floating red laser dot overlay |
| `Sources/MeowCursorCore/AppDelegate.swift` | macOS menu bar (`NSStatusItem`) & app lifecycle |

## Credits & License

- Ported from the Windows [meow-cursor](https://github.com/nongbirb/meow-cursor) project.
- Cat meow audio sample: [LITTLE CAT MEOW by escobarrb26](https://freesound.org/people/escobarrb26/sounds/538527/) (CC0).
- Released under the [MIT License](LICENSE).
