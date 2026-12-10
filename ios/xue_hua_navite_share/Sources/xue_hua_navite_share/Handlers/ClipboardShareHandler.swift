import Flutter
import UIKit
import UniformTypeIdentifiers

/// Handles copying shared text, URLs, and file URLs to `UIPasteboard.general` on the main thread.
final class ClipboardShareHandler {
  func handle(request: ShareRequest, result: @escaping FlutterResult) {
    var strings: [String] = []
    var urls: [URL] = []

    for raw in request.rawItems {
      let type = (raw["type"] as? String) ?? "file"
      switch type {
      case "text":
        if let text = raw["text"] as? String, !text.isEmpty {
          strings.append(text)
        }
      case "url":
        if let msg = raw["text"] as? String, !msg.isEmpty {
          strings.append(msg)
        }
        if let uriStr = raw["uri"] as? String, let url = URL(string: uriStr) {
          urls.append(url)
        }
      case "memory":
        if let typedData = raw["bytes"] as? FlutterStandardTypedData {
          let fileName = (raw["fileName"] as? String) ?? "shared_file.bin"
          if let fileUrl = ShareTempFileStore.writeTempFile(data: typedData.data, fileName: fileName) {
            urls.append(fileUrl)
          }
        }
      default:
        if let filePath = raw["filePath"] as? String, !filePath.isEmpty {
          let fileUrl = URL(fileURLWithPath: filePath)
          if FileManager.default.fileExists(atPath: fileUrl.path) {
            urls.append(fileUrl)
          }
        }
      }
    }

    let topText = request.text ?? request.uri ?? ""
    if !topText.isEmpty, !strings.contains(topText) {
      strings.insert(topText, at: 0)
    }

    var pasteItems: [[String: Any]] = []
    for text in strings {
      pasteItems.append([UTType.utf8PlainText.identifier: text])
    }
    for url in urls {
      if url.isFileURL {
        pasteItems.append([UTType.fileURL.identifier: url])
      } else {
        pasteItems.append([UTType.url.identifier: url])
      }
    }

    guard !pasteItems.isEmpty else {
      result([
        "status": "error",
        "message": "No valid content to copy to iOS pasteboard.",
      ])
      return
    }

    DispatchQueue.main.async {
      UIPasteboard.general.items = pasteItems
      result([
        "status": "success",
        "selectedActivityType": "com.apple.UIKit.activity.CopyToPasteboard",
        "message": "Copied shared items to iOS pasteboard.",
      ])
    }
  }
}
