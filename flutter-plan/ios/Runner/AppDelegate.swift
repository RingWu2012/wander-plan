import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let themeChannelName = "wander_plan/theme"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    configureThemeChannel()
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  private func configureThemeChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return
    }

    let channel = FlutterMethodChannel(
      name: themeChannelName,
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setAppThemeMode" else {
        result(FlutterMethodNotImplemented)
        return
      }

      guard
        let args = call.arguments as? [String: Any],
        let mode = args["mode"] as? String
      else {
        result(
          FlutterError(
            code: "invalid_args",
            message: "Missing theme mode",
            details: nil
          )
        )
        return
      }

      self?.applyThemeMode(mode)
      result(nil)
    }
  }

  private func applyThemeMode(_ mode: String) {
    guard #available(iOS 13.0, *) else { return }

    let style: UIUserInterfaceStyle
    switch mode {
    case "light":
      style = .light
    case "dark":
      style = .dark
    default:
      style = .unspecified
    }

    applyUserInterfaceStyle(style)
  }

  @available(iOS 13.0, *)
  private func applyUserInterfaceStyle(_ style: UIUserInterfaceStyle) {
    if let window = window {
      window.overrideUserInterfaceStyle = style
      window.rootViewController?.overrideUserInterfaceStyle = style
    }

    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .forEach { sceneWindow in
        sceneWindow.overrideUserInterfaceStyle = style
        sceneWindow.rootViewController?.overrideUserInterfaceStyle = style
      }
  }
}
