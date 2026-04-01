import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let themeChannelName = "wander_plan/theme"
  private let mediaChannelName = "wander_plan/media"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    configureThemeChannel()
    configureMediaChannel()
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

  private func configureMediaChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return
    }

    let channel = FlutterMethodChannel(
      name: mediaChannelName,
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "saveImageToPhotos" else {
        result(FlutterMethodNotImplemented)
        return
      }

      guard
        let args = call.arguments as? [String: Any],
        let path = args["path"] as? String
      else {
        result(
          FlutterError(
            code: "invalid_args",
            message: "Missing image path",
            details: nil
          )
        )
        return
      }

      self?.saveImageToPhotos(path: path, result: result)
    }
  }

  private func saveImageToPhotos(path: String, result: @escaping FlutterResult) {
    let fileURL = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: fileURL.path) else {
      result(
        FlutterError(
          code: "file_not_found",
          message: "Image file not found",
          details: path
        )
      )
      return
    }

    let handler: (PHAuthorizationStatus) -> Void = { status in
      let isAuthorized: Bool
      if #available(iOS 14, *) {
        isAuthorized = status == .authorized || status == .limited
      } else {
        isAuthorized = status == .authorized
      }

      guard isAuthorized else {
        result(
          FlutterError(
            code: "permission_denied",
            message: "Photo library access denied",
            details: nil
          )
        )
        return
      }

      PHPhotoLibrary.shared().performChanges({
        let request = PHAssetCreationRequest.forAsset()
        request.addResource(with: .photo, fileURL: fileURL, options: nil)
      }) { success, error in
        if let error {
          result(
            FlutterError(
              code: "save_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
          return
        }
        result(success)
      }
    }

    if #available(iOS 14, *) {
      PHPhotoLibrary.requestAuthorization(for: .addOnly, handler: handler)
    } else {
      PHPhotoLibrary.requestAuthorization(handler)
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
