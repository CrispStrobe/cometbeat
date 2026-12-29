import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var documentMenu: UIDocumentInteractionController?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CometBeatDocumentExport")!
    FlutterMethodChannel(
      name: "com.crispstrobe.cometbeat/document_export", binaryMessenger: registrar.messenger()
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "present" else { result(FlutterMethodNotImplemented); return }
      guard let args = call.arguments as? [String: Any],
            let name = args["name"] as? String,
            let bytes = args["bytes"] as? FlutterStandardTypedData else {
        result(false)
        return
      }
      result(self?.presentDocument(name: name, data: bytes.data) ?? false)
    }
  }

  private func presentDocument(name: String, data: Data) -> Bool {
    guard let view = UIApplication.shared.connectedScenes
      .compactMap({ $0 as? UIWindowScene })
      .first(where: { $0.activationState == .foregroundActive })?
      .keyWindow?.rootViewController?.view else { return false }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("ScoreExport")
    let filename = URL(fileURLWithPath: name).lastPathComponent
    guard !filename.isEmpty, filename != ".", filename != ".." else { return false }
    let url = directory.appendingPathComponent(filename)
    do {
      // The chooser only needs the most recent export on disk.
      if FileManager.default.fileExists(atPath: directory.path) {
        try FileManager.default.removeItem(at: directory)
      }
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try data.write(to: url, options: .atomic)
    } catch {
      return false
    }
    let menu = UIDocumentInteractionController(url: url)
    documentMenu = menu
    let anchor = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
    return menu.presentOptionsMenu(from: anchor, in: view, animated: true)
  }
}
