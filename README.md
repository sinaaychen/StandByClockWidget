# StandBy Clock & Apple Device Batteries Widget (iOS 27.3)

A native SwiftUI + WidgetKit + ActivityKit project built for **iPhone running iOS 27.3** (Xcode 27.3 / Swift 6).

## What's Included

1. **`StandByClockBatteryWidget`** (`systemSmall` & `systemMedium`):
   - Small uppercase date centered above a large rounded digital clock
   - Apple device battery rings or compact bars positioned right beside the clock
   - Minute-aligned 60-entry `AppIntentTimelineProvider` (ticks cleanly every minute with 1 reload/hour)
   - Supports **StandBy Night Mode** (red low-light tint via `.widgetAccentable()`)
   - Customizable directly in StandBy (12h/24h, accent color, rings vs. bars)

2. **`StandByClockOnlyWidget`** (`systemSmall`):
   - Oversized centered clock with small date above
   - Designed to sit in the **left slot** of StandBy's **Modular** face right beside **Apple's built-in Batteries widget** in the right slot (recommended if you want live **AirPods** and **Apple Watch** batteries, since Apple does not expose AirPods battery levels to third-party apps).

3. **`StandByFullScreenLiveActivity`** (`ActivityConfiguration`):
   - Optional full-screen, edge-to-edge landscape StandBy layout with small date above a huge centered live-ticking clock and synced Apple device batteries on the right.

## Important iOS 27.3 Platform Notes

- **AirPods & Bluetooth accessories**: iOS does not provide a public API for third-party widgets to read AirPods or Apple Pencil battery levels. Only Apple's built-in **Batteries** widget has system access to them.
  - **Best workaround for AirPods + Apple Watch**: Use StandBy's **Modular** face with **`StandBy Big Clock`** on the left and Apple's built-in **Batteries** widget on the right.
  - **For iPhone, iPad, Mac, and Apple Watch**: Install this app on your devices signed into the same iCloud account; `StandBySharedStore` syncs each device's battery via `NSUbiquitousKeyValueStore` + App Group.
- **iPhone battery granularity**: Since iOS 17, Apple reports `UIDevice.current.batteryLevel` to third-party apps in 5% increments.

## Building in Xcode 27.3 (macOS)

1. Copy the `StandByClockWidget/` folder to your Mac.
2. Either generate the `.xcodeproj` automatically with [XcodeGen](https://github.com/yonaskolb/XcodeGen):
   ```bash
   brew install xcodegen
   cd StandByClockWidget
   xcodegen generate
   open StandByClockWidget.xcodeproj
   ```
   Or create a new iOS App in Xcode 27.3, add a **Widget Extension** target, and add the files from `Shared/`, `StandByClockApp/`, and `StandByClockWidget/`.
3. Update `com.yourname` and `group.com.yourname.standbyclock` in `project.yml` and `Shared/StandByModels.swift` to match your Apple Developer Team & Signing settings.
4. Enable capabilities on both targets:
   - **App Groups** (`group.com.yourname.standbyclock`)
   - **iCloud → Key-value storage**
5. Build & run `StandByClockApp` on your iPhone running iOS 27.3.

## Adding to StandBy on iOS 27.3

1. Open **Settings → StandBy** and make sure **StandBy** is on.
2. Put your iPhone on a charger in landscape orientation (or fold **iPhone Duo** like a book/tent).
3. Unlock, **touch and hold** the StandBy face, then tap **Customize** (or **Add** → **Modular** face).
4. Tap a widget slot → **Add (+)** → search **StandBy Clock**:
   - Choose **StandBy Clock & Batteries** for the all-in-one layout, **or**
   - Choose **StandBy Big Clock** on the left + Apple's **Batteries** widget on the right.
