import Cocoa
import FlutterMacOS

/// macOS entrypoint for `xue_hua_navite_share`.
public class XueHuaNaviteSharePlugin: NSObject, FlutterPlugin {
  private static let channelName = "xue_hua_navite_share"

  private let capabilitiesHandler = CapabilitiesHandler()
  private let pasteboardHandler: PasteboardShareHandler
  private let finderRevealHandler = FinderRevealHandler()
  private let coordinator: SharingServiceCoordinator

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger
    )
    let instance = XueHuaNaviteSharePlugin(registrar: registrar)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public init(registrar: FlutterPluginRegistrar? = nil) {
    let pasteboard = PasteboardShareHandler()
    self.pasteboardHandler = pasteboard
    self.coordinator = SharingServiceCoordinator(
      registrar: registrar,
      pasteboardHandler: pasteboard
    )
    super.init()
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
    let items = ShareItemBuilder.prepareShareItems(from: args, materializeMemory: false)
    if items.isEmpty {
      result(false)
      return
    }
    let targetService = (args["targetService"] as? String) ?? "systemSheet"
    if targetService == "systemClipboard" || targetService == "fileExplorer" {
      result(true)
      return
    }
    if targetService != "systemSheet",
       let serviceName = SharingServiceMapper.resolveServiceName(
         targetService: targetService,
         args: args
       ),
       let service = NSSharingService(named: serviceName)
    {
      result(service.canPerform(withItems: items))
      return
    }
    let fallbackToClipboard = (args["fallbackToClipboard"] as? Bool) ?? true
    if fallbackToClipboard {
      result(true)
      return
    }
    let standardServices: [NSSharingService.Name] = [
      .sendViaAirDrop,
      .composeEmail,
      .composeMessage,
      .addToSafariReadingList,
      .cloudSharing,
    ]
    let hasService = standardServices.contains { name in
      NSSharingService(named: name)?.canPerform(withItems: items) ?? false
    }
    result(hasService)
  }

  private func handleShare(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result([
        "status": "error",
        "message": "Invalid arguments passed to macOS share.",
      ])
      return
    }

    let targetService = (args["targetService"] as? String) ?? "systemSheet"
    let shareItems = ShareItemBuilder.prepareShareItems(from: args, materializeMemory: true)
    if shareItems.isEmpty {
      result([
        "status": "error",
        "message": "No valid share items could be prepared on macOS.",
      ])
      return
    }

    if targetService == "systemClipboard" {
      pasteboardHandler.handle(items: shareItems, result: result, isFallback: false)
      return
    }

    if targetService == "fileExplorer" {
      finderRevealHandler.handle(items: shareItems, result: result)
      return
    }

    if targetService != "systemSheet" {
      coordinator.shareWithTargetService(
        targetService: targetService,
        items: shareItems,
        args: args,
        result: result
      )
      return
    }

    coordinator.showSystemPicker(items: shareItems, args: args, result: result)
  }
}
