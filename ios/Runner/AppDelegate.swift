import AVFoundation
import Flutter
import MediaPlayer
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let volumeChannelName = "com.example.zikr/volume_counter"
  private var volumeChannel: FlutterMethodChannel?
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
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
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
