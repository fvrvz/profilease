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
      if call.method == "playChime" {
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
