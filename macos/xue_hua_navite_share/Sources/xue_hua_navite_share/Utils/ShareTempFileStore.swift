import Foundation

/// Manages isolated temporary files materialized from in-memory share items on macOS.
enum ShareTempFileStore {
  private static let tempDirName = "xue_hua_share_temp"

  static func writeTempFile(data: Data, fileName: String) -> URL? {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(
      tempDirName,
      isDirectory: true
    )
    do {
      try FileManager.default.createDirectory(
        at: tempDir,
        withIntermediateDirectories: true,
        attributes: nil
      )
      let sanitized = fileName.replacingOccurrences(
        of: "[^a-zA-Z0-9._-]",
        with: "_",
        options: .regularExpression
      )
      let uniqueSuffix = UUID().uuidString.prefix(8)
      let fileUrl = tempDir.appendingPathComponent(
        "\(Int(Date().timeIntervalSince1970 * 1000))_\(uniqueSuffix)_\(sanitized)"
      )
      try data.write(to: fileUrl, options: .atomic)
      return fileUrl
    } catch {
      return nil
    }
  }

  static func cleanup() -> Int {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(
      tempDirName,
      isDirectory: true
    )
    guard FileManager.default.fileExists(atPath: tempDir.path) else {
      return 0
    }
    var deletedCount = 0
    if let files = try? FileManager.default.contentsOfDirectory(
      at: tempDir,
      includingPropertiesForKeys: nil
    ) {
      for fileUrl in files {
        if (try? FileManager.default.removeItem(at: fileUrl)) != nil {
          deletedCount += 1
        }
      }
    }
    return deletedCount
  }
}
