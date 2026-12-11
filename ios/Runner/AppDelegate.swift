import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // The game plays no audio — this only declares how it behaves as an audio
    // citizen. .ambient with .mixWithOthers means opening it never interrupts
    // Music or Podcasts. Originally added for the audioplayers plugin, which is
    // gone; kept because it costs nothing and it was part of the launch
    // sequence that settled the iOS black-screen bug.
    do {
      try AVAudioSession.sharedInstance().setCategory(
        .ambient,
        mode: .default,
        options: [.mixWithOthers]
      )
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      // Non-fatal — the app still works without audio.
      print("[GeoGuess] AVAudioSession setup failed: \(error)")
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Called once the implicit FlutterEngine created by the storyboard's
  /// FlutterViewController is ready. Registering here is what makes
  /// firebase_core, firebase_auth, cloud_firestore, shared_preferences,
  /// audioplayers and in_app_purchase reachable from Dart — without it every
  /// plugin call fails with MissingPluginException.
  func didInitializeImplicitFlutterEngine(_ engineBridge: any FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
