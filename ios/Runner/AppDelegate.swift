import AVFoundation
import Flutter
import MediaPlayer
import UIKit
import UserNotifications
import flutter_local_notifications
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let volumeChannelName = "com.example.zikr/volume_counter"
  private let exportChannelName = "com.example.zikr/report_export"
  private let homeWidgetChannelName = "com.example.zikr/home_widget"
  private let widgetAppGroupId = "group.com.example.zikr.shared"
  private var volumeChannel: FlutterMethodChannel?
  private var exportChannel: FlutterMethodChannel?
  private var homeWidgetChannel: FlutterMethodChannel?
  private var volumeCountingActive = false
  private var countOnVolumeDown = false
  private var volumeObservation: NSKeyValueObservation?
  private var hiddenVolumeView: MPVolumeView?
  private var anchorVolume: Float = 0.5
  private var originalVolume: Float?
  private var isProgrammaticReset = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: volumeChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        if call.method == "setConfig",
           let args = call.arguments as? [String: Any] {
          let active = args["active"] as? Bool ?? false
          let countDown = args["countDown"] as? Bool ?? false
          self.updateVolumeMonitoring(active: active, countDown: countDown)
          result(nil)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.volumeChannel = channel

      let exportCh = FlutterMethodChannel(
        name: exportChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      exportCh.setMethodCallHandler { [weak self] call, result in
        self?.handleExportCall(call: call, result: result)
      }
      self.exportChannel = exportCh

      let widgetCh = FlutterMethodChannel(
        name: homeWidgetChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      widgetCh.setMethodCallHandler { [weak self] call, result in
        self?.handleHomeWidgetCall(call: call, result: result)
      }
      self.homeWidgetChannel = widgetCh
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    let ud = UserDefaults(suiteName: widgetAppGroupId) ?? .standard
    if let raw = ud.string(forKey: "pendingDeltas"), !raw.isEmpty, raw != "[]" {
      homeWidgetChannel?.invokeMethod("onWidgetUpdated", arguments: nil)
    }
  }

  override func applicationWillResignActive(_ application: UIApplication) {
    stopVolumeObserver(restoreOriginal: true)
    super.applicationWillResignActive(application)
  }

  private func updateVolumeMonitoring(active: Bool, countDown: Bool) {
    volumeCountingActive = active
    countOnVolumeDown = countDown
    if active {
      startVolumeObserver()
    } else {
      stopVolumeObserver(restoreOriginal: true)
    }
  }

  private func startVolumeObserver() {
    guard volumeObservation == nil else { return }

    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.ambient, options: [.mixWithOthers])
      try session.setActive(true)
    } catch {}

    let current = session.outputVolume
    originalVolume = current
    anchorVolume = (current <= 0.06 || current >= 0.94) ? 0.5 : current

    installHiddenVolumeView()
    if abs(current - anchorVolume) > 0.01 {
      setSystemSliderVolume(anchorVolume)
    }

    volumeObservation = session.observe(\.outputVolume, options: [.new]) { [weak self] _, change in
      guard let self = self,
            self.volumeCountingActive,
            !self.isProgrammaticReset,
            let newVol = change.newValue else { return }

      DispatchQueue.main.async {
        let delta = newVol - self.anchorVolume
        if delta > 0.001 {
          self.volumeChannel?.invokeMethod("onVolumeButton", arguments: "up")
          self.setSystemSliderVolume(self.anchorVolume)
        } else if delta < -0.001 {
          if self.countOnVolumeDown {
            self.volumeChannel?.invokeMethod("onVolumeButton", arguments: "down")
            self.setSystemSliderVolume(self.anchorVolume)
          } else {
            self.anchorVolume = newVol <= 0.06 ? 0.06 : newVol
          }
        }
      }
    }
  }

  private func stopVolumeObserver(restoreOriginal: Bool) {
    volumeObservation?.invalidate()
    volumeObservation = nil
    if restoreOriginal, let orig = originalVolume {
      setSystemSliderVolume(orig)
      originalVolume = nil
    }
    hiddenVolumeView?.removeFromSuperview()
    hiddenVolumeView = nil
  }

  private func installHiddenVolumeView() {
    guard hiddenVolumeView == nil else { return }
    guard let hostView = window?.rootViewController?.view else { return }
    let volumeView = MPVolumeView(frame: CGRect(x: -1000, y: -1000, width: 1, height: 1))
    volumeView.alpha = 0.01
    hostView.addSubview(volumeView)
    hiddenVolumeView = volumeView
  }

  private func handleExportCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "shareFile":
      guard let rawFilename = args["filename"] as? String,
            let typedBytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing filename or bytes", details: nil))
        return
      }
      let safeName = URL(fileURLWithPath: rawFilename).lastPathComponent
      let exportDir = FileManager.default.temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
      do {
        try FileManager.default.createDirectory(at: exportDir, withIntermediateDirectories: true)
        let targetUrl = exportDir.appendingPathComponent(safeName)
        try typedBytes.data.write(to: targetUrl, options: .atomic)
        var items: [Any] = [targetUrl]
        if let text = args["text"] as? String, !text.isEmpty {
          items.append(text)
        }
        DispatchQueue.main.async { [weak self] in
          self?.presentShareSheet(items: items, result: result)
        }
      } catch {
        result(FlutterError(code: "SHARE_ERROR", message: error.localizedDescription, details: nil))
      }

    case "saveFile":
      guard let rawFilename = args["filename"] as? String,
            let typedBytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing filename or bytes", details: nil))
        return
      }
      let safeName = URL(fileURLWithPath: rawFilename).lastPathComponent
      guard let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
        result(FlutterError(code: "SAVE_ERROR", message: "Documents directory unavailable", details: nil))
        return
      }
      let targetUrl = docsDir.appendingPathComponent(safeName)
      do {
        try typedBytes.data.write(to: targetUrl, options: .atomic)
        result(targetUrl.path)
      } catch {
        result(FlutterError(code: "SAVE_ERROR", message: error.localizedDescription, details: nil))
      }

    case "shareText":
      guard let text = args["text"] as? String, !text.isEmpty else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing text", details: nil))
        return
      }
      DispatchQueue.main.async { [weak self] in
        self?.presentShareSheet(items: [text], result: result)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func handleHomeWidgetCall(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let ud = UserDefaults(suiteName: widgetAppGroupId) ?? .standard
    switch call.method {
    case "updateWidgetState":
      guard let args = call.arguments as? [String: Any] else {
        result(FlutterError(code: "INVALID_ARGS", message: "Expected map arguments", details: nil))
        return
      }
      ud.set(args["activeZikrKey"] as? String ?? "subhanallah", forKey: "activeZikrKey")
      if let comboKey = args["activeComboKey"] as? String, !comboKey.isEmpty {
        ud.set(comboKey, forKey: "activeComboKey")
      } else {
        ud.removeObject(forKey: "activeComboKey")
      }
      ud.set(args["activeTitle"] as? String ?? "সুবহানাল্লাহ", forKey: "activeTitle")
      ud.set((args["activeCount"] as? NSNumber)?.intValue ?? 0, forKey: "activeCount")
      ud.set((args["activeTarget"] as? NSNumber)?.intValue ?? 33, forKey: "activeTarget")
      ud.set((args["todayTotal"] as? NSNumber)?.intValue ?? 0, forKey: "todayTotal")
      ud.set(args["todayDateKey"] as? String ?? "", forKey: "todayDateKey")
      ud.set((args["streakDays"] as? NSNumber)?.intValue ?? 0, forKey: "streakDays")
      ud.set((args["streakIfTodayZero"] as? NSNumber)?.intValue ?? 0, forKey: "streakIfTodayZero")
      ud.set(args["isDarkMode"] as? Bool ?? false, forKey: "isDarkMode")
      ud.set(args["isOledMode"] as? Bool ?? false, forKey: "isOledMode")
      ud.set(args["useBengaliDigits"] as? Bool ?? true, forKey: "useBengaliDigits")
      ud.set(args["isEnglish"] as? Bool ?? false, forKey: "isEnglish")
      ud.synchronize()
      #if canImport(WidgetKit)
      if #available(iOS 14.0, *) {
        WidgetCenter.shared.reloadAllTimelines()
      }
      #endif
      result(nil)

    case "consumePendingIncrements":
      guard let raw = ud.string(forKey: "pendingDeltas"),
            let data = raw.data(using: .utf8),
            let decoded = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
        result([])
        return
      }
      ud.removeObject(forKey: "pendingDeltas")
      ud.synchronize()
      result(decoded)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func presentShareSheet(items: [Any], result: @escaping FlutterResult) {
    guard var topVC = window?.rootViewController else {
      result(false)
      return
    }
    while let presented = topVC.presentedViewController {
      topVC = presented
    }
    let activityVC = UIActivityViewController(activityItems: items, applicationActivities: nil)
    if let popover = activityVC.popoverPresentationController {
      popover.sourceView = topVC.view
      popover.sourceRect = CGRect(
        x: topVC.view.bounds.midX,
        y: topVC.view.bounds.midY,
        width: 1,
        height: 1
      )
      popover.permittedArrowDirections = []
    }
    topVC.present(activityVC, animated: true) {
      result(true)
    }
  }

  private func setSystemSliderVolume(_ target: Float) {
    guard let slider = hiddenVolumeView?.subviews.compactMap({ $0 as? UISlider }).first else {
      return
    }
    isProgrammaticReset = true
    slider.value = target
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
      self?.isProgrammaticReset = false
    }
  }
}
