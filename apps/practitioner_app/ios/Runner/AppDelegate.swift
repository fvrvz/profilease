import AudioToolbox
import AVFAudio
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var chimePlayer: AVAudioPlayer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.profilease/sound",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "getAppVersion" {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.7.2"
        result(ver)
      } else if call.method == "listNotificationTones" {
        result([
          ["id": "ios:1007", "label": "Tri-Tone", "sublabel": "iOS system alert"],
          ["id": "ios:1008", "label": "New Mail", "sublabel": "iOS notification alert"],
          ["id": "ios:1013", "label": "Bell", "sublabel": "iOS chime alert"],
          ["id": "ios:1016", "label": "Tweet", "sublabel": "iOS short alert"],
          ["id": "ios:1315", "label": "Anticipate", "sublabel": "iOS gentle alert"],
          ["id": "ios:1307", "label": "Telegraph", "sublabel": "iOS crisp alert"],
        ])
      } else if call.method == "playChime" {
        let args = call.arguments as? [String: Any]
        let tone = args?["tone"] as? String ?? "chime"
        self?.playTone(tone)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func playTone(_ tone: String) {
    if tone.hasPrefix("ios:"), let id = UInt32(tone.dropFirst(4)) {
      AudioServicesPlaySystemSound(id)
      return
    }
    if tone == "native" {
      AudioServicesPlaySystemSound(1007)
      return
    }
    if tone == "bell" {
      AudioServicesPlaySystemSound(1013)
      return
    }
    let key = FlutterDartProject.lookupKey(forAsset: "assets/sounds/appointment_chime.wav")
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else {
      AudioServicesPlaySystemSound(1007)
      return
    }
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
      try AVAudioSession.sharedInstance().setActive(true)
      let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      player.prepareToPlay()
      player.play()
      chimePlayer = player
    } catch {
      AudioServicesPlaySystemSound(1007)
    }
  }
}
