#include "xue_hua_navite_share_plugin.h"

#include <windows.h>

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

#include "handlers/clipboard_share_handler.h"
#include "handlers/explorer_share_handler.h"
#include "handlers/mail_share_handler.h"
#include "models/share_payload.h"
#include "utils/temp_file_store.h"

namespace xue_hua_navite_share {

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

constexpr char kChannelName[] = "xue_hua_navite_share";

EncodableMap MakeResultMap(const std::string& status,
                           const std::string& selected_activity,
                           const std::string& message) {
  EncodableMap res;
  res[EncodableValue("status")] = EncodableValue(status);
  if (!selected_activity.empty()) {
    res[EncodableValue("selectedActivityType")] =
        EncodableValue(selected_activity);
  }
  if (!message.empty()) {
    res[EncodableValue("message")] = EncodableValue(message);
  }
  return res;
}

}  // namespace

// static
void XueHuaNaviteSharePlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), kChannelName,
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<XueHuaNaviteSharePlugin>(registrar);

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto& call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

XueHuaNaviteSharePlugin::XueHuaNaviteSharePlugin(
    flutter::PluginRegistrarWindows* registrar)
    : registrar_(registrar) {}

XueHuaNaviteSharePlugin::~XueHuaNaviteSharePlugin() {}

HWND XueHuaNaviteSharePlugin::GetRootWindow() const {
  if (!registrar_ || !registrar_->GetView()) {
    return GetActiveWindow();
  }
  HWND view_hwnd = registrar_->GetView()->GetNativeWindow();
  HWND root = GetAncestor(view_hwnd, GA_ROOT);
  return root ? root : view_hwnd;
}

void XueHuaNaviteSharePlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const std::string& method = method_call.method_name();

  if (method == "getCapabilities") {
    HandleGetCapabilities(std::move(result));
    return;
  }
  if (method == "cleanupTempFiles") {
    HandleCleanupTempFiles(std::move(result));
    return;
  }

  const auto* args = std::get_if<EncodableMap>(method_call.arguments());
  if (!args) {
    result->Error("INVALID_ARGUMENTS",
                  "Expected a map of arguments for Windows share.");
    return;
  }

  if (method == "canShare") {
    HandleCanShare(*args, std::move(result));
  } else if (method == "share") {
    HandleShare(*args, std::move(result));
  } else {
    result->NotImplemented();
  }
}

void XueHuaNaviteSharePlugin::HandleGetCapabilities(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  EncodableMap map;
  map[EncodableValue("platform")] = EncodableValue("windows");
  map[EncodableValue("supportsSystemShareSheet")] = EncodableValue(false);
  map[EncodableValue("supportsFileSharing")] = EncodableValue(true);
  map[EncodableValue("supportsMultipleFiles")] = EncodableValue(true);
  map[EncodableValue("supportsMemoryBytesSharing")] = EncodableValue(true);
  map[EncodableValue("supportsTargetedServices")] = EncodableValue(true);
  map[EncodableValue("supportsAnchorPopover")] = EncodableValue(false);
  map[EncodableValue("supportsExcludedActivities")] = EncodableValue(false);
  map[EncodableValue("supportsChosenTargetCallback")] = EncodableValue(true);

  EncodableList services = {
      EncodableValue("mail"),
      EncodableValue("systemClipboard"),
      EncodableValue("fileExplorer"),
  };
  map[EncodableValue("availableServices")] = EncodableValue(services);
  result->Success(EncodableValue(map));
}

void XueHuaNaviteSharePlugin::HandleCanShare(
    const EncodableMap& args,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  auto it = args.find(EncodableValue("items"));
  if (it != args.end() && std::holds_alternative<EncodableList>(it->second)) {
    const auto& items = std::get<EncodableList>(it->second);
    result->Success(EncodableValue(!items.empty()));
    return;
  }
  result->Success(EncodableValue(false));
}

void XueHuaNaviteSharePlugin::HandleCleanupTempFiles(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  result->Success(EncodableValue(TempFileStore::Cleanup()));
}

void XueHuaNaviteSharePlugin::HandleShare(
    const EncodableMap& args,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  SharePayload payload = SharePayload::FromArguments(args);
  HWND hwnd = GetRootWindow();

  // 1. Direct System Clipboard share
  if (payload.target_service == "systemClipboard") {
    bool ok =
        ClipboardShareHandler::Copy(payload.combined_text, payload.file_paths);
    result->Success(EncodableValue(MakeResultMap(
        ok ? "success" : "error", "systemClipboard",
        ok ? "Copied shared payload to Windows Clipboard."
           : "Failed to copy payload to Windows Clipboard.")));
    return;
  }

  // 2. Direct Windows Explorer reveal (`fileExplorer`)
  if (payload.target_service == "fileExplorer") {
    bool ok = ExplorerShareHandler::RevealFiles(payload.file_paths);
    result->Success(EncodableValue(MakeResultMap(
        ok ? "success" : "unavailable", "fileExplorer",
        ok ? "Revealed shared file(s) in Windows Explorer."
           : "No valid local files to reveal in Windows Explorer.")));
    return;
  }

  // 3. Direct Mail (`mailto:`)
  if (payload.target_service == "mail") {
    if (MailShareHandler::Launch(hwnd, payload)) {
      ClipboardShareHandler::Copy(payload.combined_text, payload.file_paths);
      result->Success(EncodableValue(MakeResultMap(
          "success", "mailto",
          "Shared via Windows mailto handler and clipboard.")));
      return;
    }
    if (payload.fallback_to_clipboard &&
        ClipboardShareHandler::Copy(payload.combined_text,
                                    payload.file_paths)) {
      result->Success(EncodableValue(MakeResultMap(
          "fallbackExecuted", "systemClipboard",
          "Windows mailto handler unavailable; copied content to clipboard.")));
      return;
    }
    result->Success(EncodableValue(MakeResultMap(
        "unavailable", "",
        "Windows mailto handler is unavailable.")));
    return;
  }

  // 4. File sharing via Windows Explorer selection + CF_HDROP Clipboard
  if (!payload.file_paths.empty()) {
    ClipboardShareHandler::Copy(payload.combined_text, payload.file_paths);
    ExplorerShareHandler::RevealFiles(payload.file_paths);
    result->Success(EncodableValue(MakeResultMap(
        "success", "windows.fileShare",
        "Staged file(s) on Windows Clipboard (CF_HDROP) and highlighted in Explorer.")));
    return;
  }

  // 5. Fallback to Windows Clipboard
  if (payload.fallback_to_clipboard &&
      ClipboardShareHandler::Copy(payload.combined_text, payload.file_paths)) {
    result->Success(EncodableValue(MakeResultMap(
        "fallbackExecuted", "systemClipboard",
        "Copied content to Windows Clipboard as fallback.")));
    return;
  }

  result->Success(EncodableValue(MakeResultMap(
      "unavailable", "",
      "No suitable Windows share handler was available.")));
}

}  // namespace xue_hua_navite_share
