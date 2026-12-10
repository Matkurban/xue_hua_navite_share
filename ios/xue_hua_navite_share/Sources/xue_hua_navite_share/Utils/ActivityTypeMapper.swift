import UIKit

/// Maps cross-platform wire names to UIKit activity types and popover arrow directions.
enum ActivityTypeMapper {
  static func mapArrowDirection(_ edge: String) -> UIPopoverArrowDirection {
    switch edge {
    case "minX":
      return .right
    case "minY":
      return .down
    case "maxX":
      return .left
    case "maxY":
      return .up
    default:
      return .any
    }
  }

  static func mapActivityType(_ name: String) -> UIActivity.ActivityType? {
    switch name {
    case "postToFacebook":
      return .postToFacebook
    case "postToTwitter":
      return .postToTwitter
    case "postToWeibo":
      return .postToWeibo
    case "message":
      return .message
    case "mail":
      return .mail
    case "print":
      return .print
    case "copyToPasteboard":
      return .copyToPasteboard
    case "assignToContact":
      return .assignToContact
    case "saveToCameraRoll":
      return .saveToCameraRoll
    case "addToReadingList":
      return .addToReadingList
    case "postToFlickr":
      return .postToFlickr
    case "postToVimeo":
      return .postToVimeo
    case "postToTencentWeibo":
      return .postToTencentWeibo
    case "airDrop":
      return .airDrop
    case "openInIBooks":
      return .openInIBooks
    case "markupAsPDF":
      return .markupAsPDF
    case "sharePlay":
      if #available(iOS 15.4, *) {
        return .sharePlay
      }
      return nil
    default:
      return nil
    }
  }
}
