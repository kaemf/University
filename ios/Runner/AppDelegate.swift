import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // iOS requires every BGTaskScheduler identifier to be registered before
    // the app finishes launching, otherwise submitTaskRequest aborts the
    // process. Must match the Dart registerPeriodicTask id and the
    // BGTaskSchedulerPermittedIdentifiers entry in Info.plist.
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "ztu_refresh",
      frequency: NSNumber(value: 3 * 60 * 60)
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Hand the runtime-resolved App Group to Dart so home_widget writes to
    // the suite SideStore actually provisioned (it rewrites the id).
    if let messenger = engineBridge.pluginRegistry
      .registrar(forPlugin: "ZtuAppGroup")?.messenger() {
      let channel = FlutterMethodChannel(
        name: "ztu/appgroup", binaryMessenger: messenger)
      channel.setMethodCallHandler { call, reply in
        reply(call.method == "get"
          ? AppGroupResolver.current()
          : FlutterMethodNotImplemented)
      }
    }
  }
}
