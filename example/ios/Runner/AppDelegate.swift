import Flutter
import UIKit
import GoogleMaps
import flutter_background_service_ios

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    SwiftFlutterBackgroundServicePlugin.taskIdentifier = "location"
    GeneratedPluginRegistrant.register(with: self)
    GMSServices.provideAPIKey("AIzaSyCSXG5XddkRF4ntaSps5ocQtqxJmKVxAog")
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
