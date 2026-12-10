import Flutter
import UIKit

/// iOS entrypoint for `xue_hua_navite_share`.
public class XueHuaNaviteSharePlugin: NSObject, FlutterPlugin {
  private static let channelName = "xue_hua_navite_share"

  private let capabilitiesHandler = CapabilitiesHandler()
  private let clipboardShareHandler = ClipboardShareHandler()
  private let mailShareHandler = MailShareHandler()
  private let systemSheetShareHandler = SystemSheetShareHandler()

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = XueHuaNaviteSharePlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "share":
      handleShare(call, result: result)
    case "canShare":
      handleCanShare(call, result: result)
    case "getCapabilities":
      capabilitiesHandler.handle(result: result)
    case "cleanupTempFiles":
      result(ShareTempFileStore.cleanup())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func handleCanShare(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result(false)
      return
    }
    let request = ShareRequest(args: args)
    result(request.hasValidShareableItem())
  }

  private func handleShare(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result([
        "status": "error",
        "message": "Invalid arguments passed to iOS share.",
      ])
      return
    }

    let request = ShareRequest(args: args)
    switch request.targetService {
    case "systemClipboard":
      clipboardShareHandler.handle(request: request, result: result)
    case "mail":
      mailShareHandler.handle(request: request, result: result)
    default:
      systemSheetShareHandler.handle(request: request, result: result)
    }
  }
}
