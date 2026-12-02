import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var chimeSound: NSSound?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    if let controller = mainFlutterWindow?.contentViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.profilease/sound",
        binaryMessenger: controller.engine.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        if call.method == "getAppVersion" {
          let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.7.2"
          result(ver)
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
  }

  private func playTone(_ tone: String) {
    if tone == "native" {
      if let sys = NSSound(named: "Glass") {
        sys.play()
      } else {
        NSSound.beep()
      }
      return
    }
    if tone == "bell" {
      if let sys = NSSound(named: "Ping") {
        sys.play()
      } else {
        NSSound.beep()
      }
      return
    }
    let key = FlutterDartProject.lookupKey(forAsset: "assets/sounds/appointment_chime.wav")
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else {
      NSSound.beep()
      return
    }
    chimeSound?.stop()
    chimeSound = NSSound(contentsOfFile: path, byReference: true)
    chimeSound?.play()
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
