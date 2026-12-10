import Cocoa
import FlutterMacOS

/// Reveals shared local files in macOS Finder on the main thread.
final class FinderRevealHandler {
  func handle(items: [Any], result: @escaping FlutterResult) {
    let fileUrls = items.compactMap { $0 as? URL }.filter { $0.isFileURL }
    if fileUrls.isEmpty {
      result([
        "status": "unavailable",
        "message": "No local files in share payload to reveal in Finder.",
      ])
      return
    }

    DispatchQueue.main.async {
      NSWorkspace.shared.activateFileViewerSelecting(fileUrls)
      result([
        "status": "success",
        "selectedActivityType": "com.apple.Finder",
        "message": "Revealed \(fileUrls.count) file(s) in macOS Finder.",
      ])
    }
  }
}
