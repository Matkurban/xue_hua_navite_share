import LinkPresentation
import UIKit

/// Custom `UIActivityItemSource` that provides rich `LPLinkMetadata` (title, URL,
/// and preview thumbnail image) and subject metadata to `UIActivityViewController`.
final class XueHuaShareActivityItemSource: NSObject, UIActivityItemSource {
  private let item: Any
  private let subject: String?
  private let title: String?
  private let previewImage: UIImage?
  private let url: URL?

  init(
    item: Any,
    subject: String? = nil,
    title: String? = nil,
    previewImage: UIImage? = nil,
    url: URL? = nil
  ) {
    self.item = item
    self.subject = subject
    self.title = title
    self.previewImage = previewImage
    self.url = url
    super.init()
  }

  func activityViewControllerPlaceholderItem(
    _ activityViewController: UIActivityViewController
  ) -> Any {
    return item
  }

  func activityViewController(
    _ activityViewController: UIActivityViewController,
    itemForActivityType activityType: UIActivity.ActivityType?
  ) -> Any? {
    return item
  }

  func activityViewController(
    _ activityViewController: UIActivityViewController,
    subjectForActivityType activityType: UIActivity.ActivityType?
  ) -> String {
    return subject ?? title ?? ""
  }

  func activityViewControllerLinkMetadata(
    _ activityViewController: UIActivityViewController
  ) -> LPLinkMetadata? {
    guard title != nil || subject != nil || previewImage != nil || url != nil else {
      return nil
    }
    let metadata = LPLinkMetadata()
    if let headerTitle = title ?? subject, !headerTitle.isEmpty {
      metadata.title = headerTitle
    }
    if let targetUrl = url ?? (item as? URL) {
      metadata.originalURL = targetUrl
      metadata.url = targetUrl
    }
    if let image = previewImage {
      let provider = NSItemProvider(object: image)
      metadata.imageProvider = provider
      metadata.iconProvider = provider
    }
    return metadata
  }
}
