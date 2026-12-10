import Flutter
import UIKit

/// Presents `UIActivityViewController` on iOS with `LPLinkMetadata`, exclusions, and iPadOS popover anchoring.
final class SystemSheetShareHandler {
  func handle(request: ShareRequest, result: @escaping FlutterResult) {
    var previewImage = request.previewImage
    var activityItems: [Any] = []
    var metadataAttached = false

    for raw in request.rawItems {
      let type = (raw["type"] as? String) ?? "file"
      let itemSubject = (raw["subject"] as? String) ?? request.subject
      if previewImage == nil,
         let itemThumb = (raw["thumbnailBytes"] as? FlutterStandardTypedData)?.data
      {
        previewImage = UIImage(data: itemThumb)
      }

      switch type {
      case "text":
        if let text = raw["text"] as? String, !text.isEmpty {
          if !metadataAttached {
            metadataAttached = true
            activityItems.append(
              XueHuaShareActivityItemSource(
                item: text,
                subject: itemSubject,
                title: request.title,
                previewImage: previewImage
              )
            )
          } else {
            activityItems.append(text)
          }
        }
      case "url":
        if let uriString = raw["uri"] as? String, let url = URL(string: uriString) {
          if let msg = raw["text"] as? String, !msg.isEmpty {
            activityItems.append(msg)
          }
          if !metadataAttached {
            metadataAttached = true
            activityItems.append(
              XueHuaShareActivityItemSource(
                item: url,
                subject: itemSubject,
                title: request.title,
                previewImage: previewImage,
                url: url
              )
            )
          } else {
            activityItems.append(url)
          }
        }
      case "memory":
        if let typedData = raw["bytes"] as? FlutterStandardTypedData, !typedData.data.isEmpty {
          let fileName = (raw["fileName"] as? String) ?? "shared_file.bin"
          if let fileUrl = ShareTempFileStore.writeTempFile(data: typedData.data, fileName: fileName) {
            if !metadataAttached {
              metadataAttached = true
              activityItems.append(
                XueHuaShareActivityItemSource(
                  item: fileUrl,
                  subject: itemSubject,
                  title: request.title ?? fileName,
                  previewImage: previewImage,
                  url: fileUrl
                )
              )
            } else {
              activityItems.append(fileUrl)
            }
          }
        }
      default:
        if let filePath = raw["filePath"] as? String, !filePath.isEmpty {
          let fileUrl = URL(fileURLWithPath: filePath)
          if FileManager.default.fileExists(atPath: fileUrl.path) {
            if !metadataAttached {
              metadataAttached = true
              activityItems.append(
                XueHuaShareActivityItemSource(
                  item: fileUrl,
                  subject: itemSubject,
                  title: request.title ?? fileUrl.lastPathComponent,
                  previewImage: previewImage,
                  url: fileUrl
                )
              )
            } else {
              activityItems.append(fileUrl)
            }
          }
        }
      }
    }

    if activityItems.isEmpty {
      result([
        "status": "error",
        "message": "No valid share items could be prepared on iOS.",
      ])
      return
    }

    DispatchQueue.main.async {
      guard let topController = ViewControllerLocator.topViewController() else {
        result([
          "status": "unavailable",
          "message": "Unable to locate active UIViewController to present share sheet.",
        ])
        return
      }

      let activityVC = UIActivityViewController(
        activityItems: activityItems,
        applicationActivities: nil
      )

      var excluded: [UIActivity.ActivityType] = request.excludedActivityTypes.compactMap(
        ActivityTypeMapper.mapActivityType
      )
      excluded.append(
        contentsOf: request.excludedCustomActivityIdentifiers.map {
          UIActivity.ActivityType(rawValue: $0)
        }
      )
      if !excluded.isEmpty {
        activityVC.excludedActivityTypes = excluded
      }

      if let popover = activityVC.popoverPresentationController {
        popover.sourceView = topController.view
        if let anchor = request.anchorRect {
          popover.sourceRect = anchor
          popover.permittedArrowDirections = ActivityTypeMapper.mapArrowDirection(
            request.preferredEdge
          )
        } else {
          let bounds = topController.view.bounds
          popover.sourceRect = CGRect(
            x: bounds.midX,
            y: bounds.midY,
            width: 1,
            height: 1
          )
          popover.permittedArrowDirections = []
        }
      }

      activityVC.completionWithItemsHandler = { activityType, completed, _, activityError in
        if let error = activityError {
          result([
            "status": "error",
            "selectedActivityType": activityType?.rawValue as Any,
            "message": error.localizedDescription,
          ])
          return
        }
        if completed {
          result([
            "status": "success",
            "selectedActivityType": (activityType?.rawValue ?? "com.apple.UIKit.activity"),
            "message": "Share completed on iOS.",
          ])
        } else {
          result([
            "status": "dismissed",
            "selectedActivityType": activityType?.rawValue as Any,
            "message": "User dismissed the iOS share sheet.",
          ])
        }
      }

      topController.present(activityVC, animated: true, completion: nil)
    }
  }
}
