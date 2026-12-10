import Flutter
import UIKit

/// Parsed cross-platform share request model for iOS handlers.
struct ShareRequest {
  let targetService: String
  let rawItems: [[String: Any]]
  let text: String?
  let uri: String?
  let subject: String?
  let title: String?
  let previewImage: UIImage?
  let anchorRect: CGRect?
  let preferredEdge: String
  let excludedActivityTypes: [String]
  let excludedCustomActivityIdentifiers: [String]
  let emailRecipients: [String]
  let ccRecipients: [String]
  let bccRecipients: [String]

  init(args: [String: Any]) {
    self.targetService = (args["targetService"] as? String) ?? "systemSheet"
    self.rawItems = (args["items"] as? [[String: Any]]) ?? []
    self.text = args["text"] as? String
    self.uri = args["uri"] as? String
    self.subject = args["subject"] as? String
    self.title = args["title"] as? String

    if let thumbData = (args["previewThumbnail"] as? FlutterStandardTypedData)?.data {
      self.previewImage = UIImage(data: thumbData)
    } else {
      self.previewImage = nil
    }

    if let rectMap = args["anchorRect"] as? [String: Double],
       let x = rectMap["x"],
       let y = rectMap["y"],
       let w = rectMap["width"],
       let h = rectMap["height"]
    {
      self.anchorRect = CGRect(x: x, y: y, width: max(w, 1), height: max(h, 1))
    } else {
      self.anchorRect = nil
    }

    self.preferredEdge = (args["preferredEdge"] as? String) ?? "maxY"
    self.excludedActivityTypes = (args["excludedActivityTypes"] as? [String]) ?? []
    self.excludedCustomActivityIdentifiers =
      (args["excludedCustomActivityIdentifiers"] as? [String]) ?? []
    self.emailRecipients = (args["emailRecipients"] as? [String]) ?? []
    self.ccRecipients = (args["ccRecipients"] as? [String]) ?? []
    self.bccRecipients = (args["bccRecipients"] as? [String]) ?? []
  }

  /// Collects deduplicated text and URL lines across `rawItems` and top-level fields.
  func collectedTextLines() -> [String] {
    var lines: [String] = []
    for raw in rawItems {
      let type = (raw["type"] as? String) ?? "file"
      switch type {
      case "text":
        if let value = raw["text"] as? String,
           !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !lines.contains(value)
        {
          lines.append(value)
        }
      case "url":
        if let msg = raw["text"] as? String,
           !msg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !lines.contains(msg)
        {
          lines.append(msg)
        }
        if let uriStr = raw["uri"] as? String,
           !uriStr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !lines.contains(uriStr)
        {
          lines.append(uriStr)
        }
      default:
        break
      }
    }

    if let topText = text,
       !topText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
       !lines.contains(topText)
    {
      lines.insert(topText, at: 0)
    }
    if let topUri = uri,
       !topUri.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
       !lines.contains(topUri)
    {
      lines.append(topUri)
    }
    return lines
  }

  /// Validates that at least one shareable item is valid without writing any temp files to disk.
  func hasValidShareableItem() -> Bool {
    if let topText = text, !topText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return true
    }
    if let topUri = uri, URL(string: topUri) != nil {
      return true
    }

    for raw in rawItems {
      let type = (raw["type"] as? String) ?? "file"
      switch type {
      case "text":
        if let value = raw["text"] as? String,
           !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
          return true
        }
      case "url":
        if let uriStr = raw["uri"] as? String, URL(string: uriStr) != nil {
          return true
        }
        if let msg = raw["text"] as? String,
           !msg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
          return true
        }
      case "memory":
        if let typedData = raw["bytes"] as? FlutterStandardTypedData, !typedData.data.isEmpty {
          return true
        }
      default:
        if let filePath = raw["filePath"] as? String,
           !filePath.isEmpty,
           FileManager.default.fileExists(atPath: filePath)
        {
          return true
        }
      }
    }
    return false
  }
}
