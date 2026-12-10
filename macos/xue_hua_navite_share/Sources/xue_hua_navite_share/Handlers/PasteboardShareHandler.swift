import Cocoa
import FlutterMacOS

/// Copies shared text and URLs to `NSPasteboard.general` on the main thread.
final class PasteboardShareHandler {
  func handle(
    items: [Any],
    result: @escaping FlutterResult,
    isFallback: Bool
  ) {
    var objectsToWrite: [NSPasteboardWriting] = []
    for item in items {
      if let str = item as? String {
        objectsToWrite.append(str as NSString)
      } else if let url = item as? URL {
        objectsToWrite.append(url as NSURL)
      }
    }

    DispatchQueue.main.async {
      let pasteboard = NSPasteboard.general
      pasteboard.clearContents()
      let success = pasteboard.writeObjects(objectsToWrite)
      result([
        "status": success ? (isFallback ? "fallbackExecuted" : "success") : "error",
        "selectedActivityType": "com.apple.pasteboard",
        "message": success
          ? "Copied shared items to macOS system pasteboard."
          : "Failed to write items to macOS pasteboard.",
      ])
    }
  }
}
