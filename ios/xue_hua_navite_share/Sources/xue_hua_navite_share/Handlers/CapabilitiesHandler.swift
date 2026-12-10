import Flutter
import UIKit

/// Reports iOS platform capabilities for `xue_hua_navite_share`.
final class CapabilitiesHandler {
  func handle(result: @escaping FlutterResult) {
    let isPad = UIDevice.current.userInterfaceIdiom == .pad
    result([
      "platform": "ios",
      "supportsSystemShareSheet": true,
      "supportsFileSharing": true,
      "supportsMultipleFiles": true,
      "supportsMemoryBytesSharing": true,
      "supportsTargetedServices": true,
      "supportsAnchorPopover": isPad,
      "supportsExcludedActivities": true,
      "supportsChosenTargetCallback": true,
      "availableServices": [
        "systemSheet",
        "airDrop",
        "messages",
        "mail",
        "readingList",
        "systemClipboard",
      ],
    ])
  }
}
