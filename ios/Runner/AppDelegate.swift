
import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    GMSServices.provideAPIKey("AIzaSyBgDZNecU491apKnCo-9Lg7ju-F07KgSaw")

    return super.application(
      application,
      didFinishLaunchingWithOptions: launchOptions
    )
  }

  func didInitializeImplicitFlutterEngine(
    _ engineBridge: FlutterImplicitEngineBridge
  ) {
    print("DEBUG: Flutter implicit engine initialized")

    GeneratedPluginRegistrant.register(
      with: engineBridge.pluginRegistry
    )

    print("DEBUG: Flutter plugins registered")
  }
}
