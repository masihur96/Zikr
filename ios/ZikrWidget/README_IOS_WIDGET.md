# iOS WidgetKit Extension Setup

The Dart bridge (`com.example.zikr/home_widget`), `AppDelegate.swift` App Group sync, and WidgetKit Swift sources (`ZikrWidgetData.swift`, `ZikrIncrementIntent.swift`, `ZikrHomeWidget.swift`) are ready in this folder.

To attach the WidgetKit extension to `ios/Runner.xcodeproj` in Xcode on macOS:

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Choose **File > New > Target... > Widget Extension** and name it `ZikrWidget` (uncheck *Include Configuration App Intent*; bundle identifier e.g. `com.example.zikr.ZikrWidget`).
3. Set the new `ZikrWidget` target's Deployment Target to **iOS 14.0+** (iOS 17.0+ enables the interactive `+1` AppIntent button directly on the Home Screen).
4. Replace the template Swift files in `ZikrWidget` with the files in `ios/ZikrWidget/`:
   - `ZikrWidgetData.swift`
   - `ZikrIncrementIntent.swift`
   - `ZikrHomeWidget.swift`
5. Enable the **App Groups** capability on BOTH targets (**Runner** and **ZikrWidget**) and add the exact group ID:
   ```
   group.com.example.zikr.shared
   ```
6. Run `pod install` inside `ios/` and build on an iOS device or simulator.
