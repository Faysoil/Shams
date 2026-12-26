import Flutter
import UIKit
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let canal = FlutterMethodChannel(
      name: "shams/widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    canal.setMethodCallHandler { appel, reponse in
      guard appel.method == "reponseVue", let creneau = appel.arguments as? Int else {
        reponse(FlutterMethodNotImplemented)
        return
      }
      if Partage.vue != creneau {
        Partage.vue = creneau
        WidgetCenter.shared.reloadAllTimelines()
      }
      reponse(nil)
    }
  }
}
