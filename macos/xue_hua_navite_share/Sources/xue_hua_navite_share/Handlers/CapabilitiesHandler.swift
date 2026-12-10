import FlutterMacOS

/// Reports macOS platform capabilities for `xue_hua_navite_share`.
final class CapabilitiesHandler {
  func handle(result: @escaping FlutterResult) {
    result([
      "platform": "macos",
      "supportsSystemShareSheet": true,
      "supportsFileSharing": true,
      "supportsMultipleFiles": true,
      "supportsMemoryBytesSharing": true,
      "supportsTargetedServices": true,
      "supportsAnchorPopover": true,
      "supportsExcludedActivities": true,
      "supportsChosenTargetCallback": true,
      "availableServices": [
        "systemSheet",
        "airDrop",
        "messages",
        "mail",
        "readingList",
        "systemClipboard",
        "fileExplorer",
      ],
    ])
  }
}
