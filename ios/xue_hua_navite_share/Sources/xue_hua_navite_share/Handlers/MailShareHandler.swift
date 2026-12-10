import Flutter
import UIKit

/// Handles direct `mailto:` sharing on iOS with full recipient, CC, BCC, and aggregated body support.
final class MailShareHandler {
  func handle(request: ShareRequest, result: @escaping FlutterResult) {
    let recipients = request.emailRecipients
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
      .joined(separator: ",")

    var components = URLComponents()
    components.scheme = "mailto"
    components.path = recipients

    var queryItems: [URLQueryItem] = []
    if let subject = request.subject ?? request.title, !subject.isEmpty {
      queryItems.append(URLQueryItem(name: "subject", value: subject))
    }

    let bodyLines = request.collectedTextLines()
    if !bodyLines.isEmpty {
      queryItems.append(URLQueryItem(name: "body", value: bodyLines.joined(separator: "\n\n")))
    }

    let ccList = request.ccRecipients
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
    if !ccList.isEmpty {
      queryItems.append(URLQueryItem(name: "cc", value: ccList.joined(separator: ",")))
    }

    let bccList = request.bccRecipients
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
    if !bccList.isEmpty {
      queryItems.append(URLQueryItem(name: "bcc", value: bccList.joined(separator: ",")))
    }

    if !queryItems.isEmpty {
      components.queryItems = queryItems
    }

    guard let mailUrl = components.url else {
      result([
        "status": "error",
        "message": "Failed to construct valid mailto URL on iOS.",
      ])
      return
    }

    DispatchQueue.main.async {
      guard UIApplication.shared.canOpenURL(mailUrl) else {
        result([
          "status": "unavailable",
          "message": "Mail URL scheme is not available on this iOS device.",
        ])
        return
      }
      UIApplication.shared.open(mailUrl, options: [:]) { success in
        result([
          "status": success ? "success" : "error",
          "selectedActivityType": "mailto",
          "message": success ? "Opened iOS Mail composer." : "Failed to open iOS Mail composer.",
        ])
      }
    }
  }
}
