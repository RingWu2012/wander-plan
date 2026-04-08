import Flutter
import MapKit
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let themeChannelName = "wander_plan/theme"
  private let mediaChannelName = "wander_plan/media"
  private let mapSnapshotChannelName = "wander_plan/map_snapshot"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    configureThemeChannel()
    configureMediaChannel()
    configureMapSnapshotChannel()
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

  private func configureMapSnapshotChannel() {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      return
    }

    let channel = FlutterMethodChannel(
      name: mapSnapshotChannelName,
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "captureShareMap" else {
        result(FlutterMethodNotImplemented)
        return
      }

      guard let args = call.arguments as? [String: Any] else {
        result(
          FlutterError(
            code: "invalid_args",
            message: "Missing map snapshot arguments",
            details: nil
          )
        )
        return
      }

      self?.captureShareMap(arguments: args, result: result)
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

  private func captureShareMap(arguments: [String: Any], result: @escaping FlutterResult) {
    let width = max(64, (arguments["width"] as? NSNumber)?.doubleValue ?? 1125)
    let height = max(64, (arguments["height"] as? NSNumber)?.doubleValue ?? 600)
    let darkMode = arguments["darkMode"] as? Bool ?? false
    let markers = parseMarkers(arguments["markers"])
    let routeCoordinates = parseCoordinates(arguments["routePoints"])
    let focusCoordinates = routeCoordinates.isEmpty
      ? markers.map(\.coordinate)
      : routeCoordinates + markers.map(\.coordinate)

    guard !focusCoordinates.isEmpty else {
      result(nil)
      return
    }

    let options = MKMapSnapshotter.Options()
    let scale = UIScreen.main.scale
    options.scale = scale
    options.size = CGSize(width: width / scale, height: height / scale)
    options.region = snapshotRegion(for: focusCoordinates)
    options.showsBuildings = true
    options.pointOfInterestFilter = .includingAll
    if #available(iOS 13.0, *) {
      options.traitCollection = UITraitCollection(userInterfaceStyle: darkMode ? .dark : .light)
    }

    let snapshotter = MKMapSnapshotter(options: options)
    snapshotter.start(with: .main) { [weak self] snapshot, error in
      if let error {
        result(
          FlutterError(
            code: "snapshot_failed",
            message: error.localizedDescription,
            details: nil
          )
        )
        return
      }

      guard let self, let snapshot else {
        result(nil)
        return
      }

      let rendered = self.renderSnapshot(
        snapshot,
        markers: markers,
        routeCoordinates: routeCoordinates,
        darkMode: darkMode
      )
      guard let data = rendered.pngData() else {
        result(
          FlutterError(
            code: "png_failed",
            message: "Failed to encode map snapshot",
            details: nil
          )
        )
        return
      }
      result(FlutterStandardTypedData(bytes: data))
    }
  }

  private func parseMarkers(_ raw: Any?) -> [MapSnapshotMarker] {
    guard let items = raw as? [[String: Any]] else { return [] }
    return items.compactMap { item in
      guard
        let latitude = (item["latitude"] as? NSNumber)?.doubleValue,
        let longitude = (item["longitude"] as? NSNumber)?.doubleValue,
        CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
      else {
        return nil
      }

      return MapSnapshotMarker(
        index: max(1, (item["index"] as? NSNumber)?.intValue ?? 1),
        name: item["name"] as? String ?? "",
        coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
      )
    }
  }

  private func parseCoordinates(_ raw: Any?) -> [CLLocationCoordinate2D] {
    guard let items = raw as? [[String: Any]] else { return [] }
    return items.compactMap { item in
      guard
        let latitude = (item["latitude"] as? NSNumber)?.doubleValue,
        let longitude = (item["longitude"] as? NSNumber)?.doubleValue
      else {
        return nil
      }
      let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
      return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
    }
  }

  private func snapshotRegion(for coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
    guard let first = coordinates.first else {
      return MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 30.5728, longitude: 104.0668),
        span: MKCoordinateSpan(latitudeDelta: 20, longitudeDelta: 20)
      )
    }

    var minLat = first.latitude
    var maxLat = first.latitude
    var minLon = first.longitude
    var maxLon = first.longitude

    for coordinate in coordinates.dropFirst() {
      minLat = min(minLat, coordinate.latitude)
      maxLat = max(maxLat, coordinate.latitude)
      minLon = min(minLon, coordinate.longitude)
      maxLon = max(maxLon, coordinate.longitude)
    }

    let latPadding = max((maxLat - minLat) * 0.32, 0.08)
    let lonPadding = max((maxLon - minLon) * 0.32, 0.08)

    let center = CLLocationCoordinate2D(
      latitude: (minLat + maxLat) / 2,
      longitude: (minLon + maxLon) / 2
    )
    let span = MKCoordinateSpan(
      latitudeDelta: min(170, max(0.12, (maxLat - minLat) + latPadding)),
      longitudeDelta: min(350, max(0.12, (maxLon - minLon) + lonPadding))
    )
    return MKCoordinateRegion(center: center, span: span)
  }

  private func renderSnapshot(
    _ snapshot: MKMapSnapshotter.Snapshot,
    markers: [MapSnapshotMarker],
    routeCoordinates: [CLLocationCoordinate2D],
    darkMode: Bool
  ) -> UIImage {
    let renderer = UIGraphicsImageRenderer(size: snapshot.image.size)
    return renderer.image { context in
      snapshot.image.draw(at: .zero)
      drawRoute(routeCoordinates, on: snapshot, in: context.cgContext, darkMode: darkMode)
      for marker in markers {
        drawMarker(marker, on: snapshot, in: context.cgContext, darkMode: darkMode)
      }
    }
  }

  private func drawRoute(
    _ coordinates: [CLLocationCoordinate2D],
    on snapshot: MKMapSnapshotter.Snapshot,
    in context: CGContext,
    darkMode: Bool
  ) {
    guard coordinates.count >= 2 else { return }

    let path = UIBezierPath()
    var hasVisiblePoint = false

    for (index, coordinate) in coordinates.enumerated() {
      let point = snapshot.point(for: coordinate)
      if index == 0 {
        path.move(to: point)
      } else {
        path.addLine(to: point)
      }
      hasVisiblePoint = true
    }

    guard hasVisiblePoint else { return }

    context.saveGState()
    context.setLineCap(.round)
    context.setLineJoin(.round)

    path.lineWidth = 10
    (darkMode ? UIColor.white.withAlphaComponent(0.32) : UIColor.black.withAlphaComponent(0.18)).setStroke()
    path.stroke()

    path.lineWidth = 6
    UIColor(red: 45 / 255, green: 124 / 255, blue: 246 / 255, alpha: 0.94).setStroke()
    path.stroke()

    context.restoreGState()
  }

  private func drawMarker(
    _ marker: MapSnapshotMarker,
    on snapshot: MKMapSnapshotter.Snapshot,
    in context: CGContext,
    darkMode: Bool
  ) {
    let center = snapshot.point(for: marker.coordinate)
    let circleRect = CGRect(x: center.x - 14, y: center.y - 14, width: 28, height: 28)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: 3), blur: 8, color: UIColor.black.withAlphaComponent(0.28).cgColor)

    let fillColor = UIColor(red: 45 / 255, green: 124 / 255, blue: 246 / 255, alpha: 0.96)
    fillColor.setFill()
    UIBezierPath(ovalIn: circleRect).fill()

    let strokeColor = darkMode ? UIColor.white.withAlphaComponent(0.95) : UIColor.white
    strokeColor.setStroke()
    let outline = UIBezierPath(ovalIn: circleRect.insetBy(dx: 0.75, dy: 0.75))
    outline.lineWidth = 1.5
    outline.stroke()
    context.restoreGState()

    let text = "\(marker.index)"
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attributes: [NSAttributedString.Key: Any] = [
      .font: UIFont.systemFont(ofSize: 13, weight: .bold),
      .foregroundColor: UIColor.white,
      .paragraphStyle: paragraph
    ]
    let textRect = CGRect(x: center.x - 12, y: center.y - 9, width: 24, height: 18)
    text.draw(in: textRect, withAttributes: attributes)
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

private struct MapSnapshotMarker {
  let index: Int
  let name: String
  let coordinate: CLLocationCoordinate2D
}
