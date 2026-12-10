import Cocoa

/// Maps cross-platform share service names, exclusions, and preferred edges to AppKit equivalents.
enum SharingServiceMapper {
  private static let knownServiceNames: [NSSharingService.Name] = [
    .sendViaAirDrop,
    .composeMessage,
    .composeEmail,
    .addToSafariReadingList,
    .cloudSharing,
  ]

  static func resolveServiceName(
    targetService: String,
    args: [String: Any]
  ) -> NSSharingService.Name? {
    switch targetService {
    case "airDrop":
      return .sendViaAirDrop
    case "messages":
      return .composeMessage
    case "mail":
      return .composeEmail
    case "readingList":
      return .addToSafariReadingList
    case "custom":
      if let customName = args["customServiceName"] as? String, !customName.isEmpty {
        return NSSharingService.Name(customName)
      }
      return nil
    default:
      return nil
    }
  }

  static func identifier(for service: NSSharingService) -> String {
    for name in knownServiceNames {
      if let candidate = NSSharingService(named: name), candidate.title == service.title {
        return name.rawValue
      }
    }
    return service.title
  }

  static func buildExcludedServiceSet(args: [String: Any]) -> Set<String> {
    var set = Set<String>()
    if let excludedTypes = args["excludedActivityTypes"] as? [String] {
      for item in excludedTypes {
        switch item {
        case "airDrop":
          set.insert(NSSharingService.Name.sendViaAirDrop.rawValue)
        case "message":
          set.insert(NSSharingService.Name.composeMessage.rawValue)
        case "mail":
          set.insert(NSSharingService.Name.composeEmail.rawValue)
        case "addToReadingList":
          set.insert(NSSharingService.Name.addToSafariReadingList.rawValue)
        default:
          break
        }
      }
    }
    if let customIds = args["excludedCustomActivityIdentifiers"] as? [String] {
      set.formUnion(customIds)
    }
    return set
  }

  static func mapPreferredEdge(_ edge: String, isFlipped: Bool) -> NSRectEdge {
    switch edge {
    case "minX":
      return .minX
    case "maxX":
      return .maxX
    case "minY":
      return isFlipped ? .minY : .maxY
    case "maxY":
      return isFlipped ? .maxY : .minY
    default:
      return isFlipped ? .maxY : .minY
    }
  }
}
