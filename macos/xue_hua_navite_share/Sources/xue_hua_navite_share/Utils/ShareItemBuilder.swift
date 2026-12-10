import Cocoa
import FlutterMacOS

/// Builds AppKit shareable items from Flutter channel arguments with an optional read-only probe mode.
enum ShareItemBuilder {
  static func prepareShareItems(
    from args: [String: Any],
    materializeMemory: Bool = true
  ) -> [Any] {
    let rawItems = (args["items"] as? [[String: Any]]) ?? []
    var items: [Any] = []

    for raw in rawItems {
      let type = (raw["type"] as? String) ?? "file"
      switch type {
      case "text":
        if let text = raw["text"] as? String, !text.isEmpty {
          items.append(text)
        }
      case "url":
        if let msg = raw["text"] as? String, !msg.isEmpty {
          items.append(msg)
        }
        if let uriStr = raw["uri"] as? String, let url = URL(string: uriStr) {
          items.append(url)
        }
      case "memory":
        if let typedData = raw["bytes"] as? FlutterStandardTypedData, !typedData.data.isEmpty {
          if materializeMemory {
            let fileName = (raw["fileName"] as? String) ?? "shared_file.bin"
            if let fileUrl = ShareTempFileStore.writeTempFile(data: typedData.data, fileName: fileName) {
              items.append(fileUrl)
            }
          } else {
            items.append(typedData.data)
          }
        }
      default:
        if let filePath = raw["filePath"] as? String, !filePath.isEmpty {
          let fileUrl = URL(fileURLWithPath: filePath)
          if FileManager.default.fileExists(atPath: fileUrl.path) {
            items.append(fileUrl)
          }
        }
      }
    }
    return items
  }
}
