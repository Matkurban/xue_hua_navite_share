import Cocoa
import FlutterMacOS

/// Coordinates `NSSharingServicePicker` and direct `NSSharingService` sessions on macOS.
final class SharingServiceCoordinator: NSObject,
  NSSharingServicePickerDelegate,
  NSSharingServiceDelegate
{
  private weak var registrar: FlutterPluginRegistrar?
  private let pasteboardHandler: PasteboardShareHandler

  private var pendingResult: FlutterResult?
  private var activePicker: NSSharingServicePicker?
  private var activeService: NSSharingService?
  private var chosenServiceName: String?
  private var excludedServiceNames: Set<String> = []
  private var pendingSubject: String?
  private var pendingRecipients: [String] = []

  init(
    registrar: FlutterPluginRegistrar?,
    pasteboardHandler: PasteboardShareHandler
  ) {
    self.registrar = registrar
    self.pasteboardHandler = pasteboardHandler
    super.init()
  }

  func shareWithTargetService(
    targetService: String,
    items: [Any],
    args: [String: Any],
    result: @escaping FlutterResult
  ) {
    let subject = (args["subject"] as? String) ?? (args["title"] as? String)
    let recipients = (args["emailRecipients"] as? [String]) ?? []
    let excluded = SharingServiceMapper.buildExcludedServiceSet(args: args)
    let fallbackToClipboard = (args["fallbackToClipboard"] as? Bool) ?? true

    DispatchQueue.main.async {
      guard let serviceName = SharingServiceMapper.resolveServiceName(
              targetService: targetService,
              args: args
            ),
            let service = NSSharingService(named: serviceName),
            service.canPerform(withItems: items)
      else {
        if fallbackToClipboard {
          self.pasteboardHandler.handle(items: items, result: result, isFallback: true)
        } else {
          result([
            "status": "unavailable",
            "message": "Requested macOS sharing service '\(targetService)' cannot perform with the provided items.",
          ])
        }
        return
      }

      self.completePendingAsSuperseded()
      self.pendingSubject = subject
      self.pendingRecipients = recipients
      self.excludedServiceNames = excluded
      self.pendingResult = result
      self.chosenServiceName = serviceName.rawValue
      self.activeService = service

      service.delegate = self
      if let subject = self.pendingSubject {
        service.subject = subject
      }
      if !self.pendingRecipients.isEmpty {
        service.recipients = self.pendingRecipients
      }
      service.perform(withItems: items)
    }
  }

  func showSystemPicker(
    items: [Any],
    args: [String: Any],
    result: @escaping FlutterResult
  ) {
    let subject = (args["subject"] as? String) ?? (args["title"] as? String)
    let recipients = (args["emailRecipients"] as? [String]) ?? []
    let excluded = SharingServiceMapper.buildExcludedServiceSet(args: args)
    let fallbackToClipboard = (args["fallbackToClipboard"] as? Bool) ?? true

    DispatchQueue.main.async {
      guard let anchorView = self.resolveAnchorView() else {
        if fallbackToClipboard {
          self.pasteboardHandler.handle(items: items, result: result, isFallback: true)
        } else {
          result([
            "status": "unavailable",
            "message": "No active macOS NSView available to anchor NSSharingServicePicker.",
          ])
        }
        return
      }

      self.completePendingAsSuperseded()
      self.pendingSubject = subject
      self.pendingRecipients = recipients
      self.excludedServiceNames = excluded
      self.pendingResult = result
      self.chosenServiceName = nil

      let picker = NSSharingServicePicker(items: items)
      picker.delegate = self
      self.activePicker = picker

      let rect = self.resolveAnchorRect(args: args, in: anchorView)
      let edge = SharingServiceMapper.mapPreferredEdge(
        (args["preferredEdge"] as? String) ?? "maxY",
        isFlipped: anchorView.isFlipped
      )
      picker.show(relativeTo: rect, of: anchorView, preferredEdge: edge)
    }
  }

  private func resolveAnchorView() -> NSView? {
    if let view = registrar?.view {
      return view
    }
    return NSApplication.shared.keyWindow?.contentView
      ?? NSApplication.shared.mainWindow?.contentView
      ?? NSApplication.shared.windows.first?.contentView
  }

  private func resolveAnchorRect(args: [String: Any], in view: NSView) -> NSRect {
    let bounds = view.bounds
    guard let rectMap = args["anchorRect"] as? [String: Double],
          let x = rectMap["x"],
          let y = rectMap["y"],
          let w = rectMap["width"],
          let h = rectMap["height"]
    else {
      return NSRect(x: bounds.midX - 1, y: bounds.midY - 1, width: 2, height: 2)
    }

    let safeW = max(w, 1.0)
    let safeH = max(h, 1.0)
    if view.isFlipped {
      return NSRect(x: x, y: y, width: safeW, height: safeH)
    } else {
      let flippedY = bounds.height - y - safeH
      return NSRect(x: x, y: max(0, flippedY), width: safeW, height: safeH)
    }
  }

  private func completePendingAsSuperseded() {
    if let pending = pendingResult {
      pendingResult = nil
      pending([
        "status": "dismissed",
        "message": "Superseded by a newer macOS share request.",
      ])
    }
  }

  // MARK: - NSSharingServicePickerDelegate

  func sharingServicePicker(
    _ sharingServicePicker: NSSharingServicePicker,
    sharingServicesForItems items: [Any],
    proposedSharingServices proposedServices: [NSSharingService]
  ) -> [NSSharingService] {
    guard !excludedServiceNames.isEmpty else {
      return proposedServices
    }
    return proposedServices.filter { service in
      let id = SharingServiceMapper.identifier(for: service)
      return !excludedServiceNames.contains(id) && !excludedServiceNames.contains(service.title)
    }
  }

  func sharingServicePicker(
    _ sharingServicePicker: NSSharingServicePicker,
    delegateFor sharingService: NSSharingService
  ) -> NSSharingServiceDelegate? {
    if let subject = pendingSubject {
      sharingService.subject = subject
    }
    if !pendingRecipients.isEmpty {
      sharingService.recipients = pendingRecipients
    }
    return self
  }

  func sharingServicePicker(
    _ sharingServicePicker: NSSharingServicePicker,
    didChoose service: NSSharingService?
  ) {
    activePicker = nil
    guard let chosen = service else {
      if let pending = pendingResult {
        pendingResult = nil
        pending([
          "status": "dismissed",
          "message": "User dismissed the macOS NSSharingServicePicker.",
        ])
      }
      return
    }
    chosenServiceName = SharingServiceMapper.identifier(for: chosen)
    activeService = chosen
  }

  // MARK: - NSSharingServiceDelegate

  func sharingService(
    _ sharingService: NSSharingService,
    sourceWindowForShareItems items: [Any],
    sharingContentScope: UnsafeMutablePointer<NSSharingService.SharingContentScope>
  ) -> NSWindow? {
    return registrar?.view?.window
      ?? NSApplication.shared.keyWindow
      ?? NSApplication.shared.mainWindow
  }

  func sharingService(
    _ sharingService: NSSharingService,
    didShareItems items: [Any]
  ) {
    activeService = nil
    guard let pending = pendingResult else { return }
    pendingResult = nil
    pending([
      "status": "success",
      "selectedActivityType": chosenServiceName ?? SharingServiceMapper.identifier(for: sharingService),
      "message": "Shared successfully via macOS NSSharingService.",
    ])
  }

  func sharingService(
    _ sharingService: NSSharingService,
    didFailToShareItems items: [Any],
    error: Error
  ) {
    activeService = nil
    guard let pending = pendingResult else { return }
    pendingResult = nil
    let nsError = error as NSError
    if nsError.domain == NSCocoaErrorDomain && nsError.code == NSUserCancelledError {
      pending([
        "status": "dismissed",
        "selectedActivityType": chosenServiceName ?? SharingServiceMapper.identifier(for: sharingService),
        "message": "User cancelled the macOS sharing service dialog.",
      ])
    } else {
      pending([
        "status": "error",
        "selectedActivityType": chosenServiceName ?? SharingServiceMapper.identifier(for: sharingService),
        "message": error.localizedDescription,
      ])
    }
  }
}
