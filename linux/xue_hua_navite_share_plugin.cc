#include "include/xue_hua_navite_share/xue_hua_navite_share_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include <cstring>
#include <string>

#include "handlers/app_chooser_handler.h"
#include "handlers/clipboard_share_handler.h"
#include "handlers/file_manager_handler.h"
#include "handlers/mail_share_handler.h"
#include "models/share_payload.h"
#include "utils/temp_file_store.h"
#include "xue_hua_navite_share_plugin_private.h"

#define XUE_HUA_NAVITE_SHARE_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), xue_hua_navite_share_plugin_get_type(), \
                              XueHuaNaviteSharePlugin))

struct _XueHuaNaviteSharePlugin {
  GObject parent_instance;
  FlPluginRegistrar* registrar;
  FlMethodChannel* channel;
};

G_DEFINE_TYPE(XueHuaNaviteSharePlugin, xue_hua_navite_share_plugin,
              g_object_get_type())

namespace {

constexpr char kChannelName[] = "xue_hua_navite_share";

FlMethodResponse* MakeShareResultResponse(const char* status,
                                          const char* selected_activity,
                                          const char* message) {
  g_autoptr(FlValue) map = fl_value_new_map();
  fl_value_set_string_take(map, "status", fl_value_new_string(status));
  if (selected_activity != nullptr) {
    fl_value_set_string_take(map, "selectedActivityType",
                             fl_value_new_string(selected_activity));
  }
  if (message != nullptr) {
    fl_value_set_string_take(map, "message", fl_value_new_string(message));
  }
  return FL_METHOD_RESPONSE(fl_method_success_response_new(map));
}

}  // namespace

FlMethodResponse* xue_hua_share_get_capabilities() {
  g_autoptr(FlValue) map = fl_value_new_map();
  fl_value_set_string_take(map, "platform", fl_value_new_string("linux"));
  fl_value_set_string_take(map, "supportsSystemShareSheet",
                           fl_value_new_bool(true));
  fl_value_set_string_take(map, "supportsFileSharing", fl_value_new_bool(true));
  fl_value_set_string_take(map, "supportsMultipleFiles",
                           fl_value_new_bool(true));
  fl_value_set_string_take(map, "supportsMemoryBytesSharing",
                           fl_value_new_bool(true));
  fl_value_set_string_take(map, "supportsTargetedServices",
                           fl_value_new_bool(true));
  fl_value_set_string_take(map, "supportsAnchorPopover",
                           fl_value_new_bool(false));
  fl_value_set_string_take(map, "supportsExcludedActivities",
                           fl_value_new_bool(false));
  fl_value_set_string_take(map, "supportsChosenTargetCallback",
                           fl_value_new_bool(true));

  g_autoptr(FlValue) services = fl_value_new_list();
  fl_value_append_take(services, fl_value_new_string("systemSheet"));
  fl_value_append_take(services, fl_value_new_string("mail"));
  fl_value_append_take(services, fl_value_new_string("systemClipboard"));
  fl_value_append_take(services, fl_value_new_string("fileExplorer"));
  fl_value_set_string_take(map, "availableServices", fl_value_ref(services));

  return FL_METHOD_RESPONSE(fl_method_success_response_new(map));
}

FlMethodResponse* xue_hua_share_can_share(FlValue* args) {
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    g_autoptr(FlValue) res = fl_value_new_bool(false);
    return FL_METHOD_RESPONSE(fl_method_success_response_new(res));
  }
  FlValue* items = fl_value_lookup_string(args, "items");
  bool non_empty = items != nullptr &&
                   fl_value_get_type(items) == FL_VALUE_TYPE_LIST &&
                   fl_value_get_length(items) > 0;
  g_autoptr(FlValue) res = fl_value_new_bool(non_empty);
  return FL_METHOD_RESPONSE(fl_method_success_response_new(res));
}

FlMethodResponse* xue_hua_share_cleanup_temp_files() {
  int deleted_count = xue_hua_navite_share::TempFileStore::Cleanup();
  g_autoptr(FlValue) res = fl_value_new_int(deleted_count);
  return FL_METHOD_RESPONSE(fl_method_success_response_new(res));
}

static void handle_share(XueHuaNaviteSharePlugin* self,
                         FlMethodCall* method_call,
                         FlValue* args) {
  if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
        "error", nullptr, "Invalid arguments passed to Linux share.");
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  xue_hua_navite_share::SharePayload payload =
      xue_hua_navite_share::SharePayload::FromArguments(args);

  // 1. Direct System Clipboard share
  if (payload.target_service == "systemClipboard") {
    std::string clip_payload = payload.combined_text;
    if (clip_payload.empty() && !payload.file_paths.empty()) {
      clip_payload = payload.file_paths.front();
    }
    bool ok = xue_hua_navite_share::ClipboardShareHandler::CopyText(
        clip_payload);
    g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
        ok ? "success" : "error", "systemClipboard",
        ok ? "Copied content to Linux GTK clipboard."
           : "Failed to copy content to GTK clipboard.");
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  // 2. Direct Linux File Manager reveal (`fileExplorer`)
  if (payload.target_service == "fileExplorer") {
    bool ok = xue_hua_navite_share::FileManagerHandler::RevealFiles(
        payload.file_paths);
    g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
        ok ? "success" : "unavailable", "fileExplorer",
        ok ? "Revealed shared file(s) in Linux file manager."
           : "No valid local files to reveal in Linux file manager.");
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  // 3. Direct Mail (`mailto:`) only when explicitly requested
  if (payload.target_service == "mail") {
    if (xue_hua_navite_share::MailShareHandler::Launch(payload)) {
      g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
          "success", "mailto",
          "Opened Linux default email client via GIO URI launcher.");
      fl_method_call_respond(method_call, response, nullptr);
      return;
    }
    if (payload.fallback_to_clipboard &&
        xue_hua_navite_share::ClipboardShareHandler::CopyText(
            payload.combined_text)) {
      g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
          "fallbackExecuted", "systemClipboard",
          "Linux mailto handler unavailable; copied content to GTK clipboard.");
      fl_method_call_respond(method_call, response, nullptr);
      return;
    }
    g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
        "unavailable", nullptr,
        "No Linux email client was available for mailto URI.");
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  // 4. Native asynchronous GTK AppChooserDialog for local/memory files
  if (!payload.file_paths.empty()) {
    xue_hua_navite_share::AppChooserHandler::PresentAsync(
        self->registrar, method_call, payload);
    return;
  }

  // 5. Text/URL systemSheet fallback to GTK clipboard
  if (payload.fallback_to_clipboard &&
      xue_hua_navite_share::ClipboardShareHandler::CopyText(
          payload.combined_text)) {
    g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
        "fallbackExecuted", "systemClipboard",
        "Copied shared content to Linux GTK clipboard as fallback.");
    fl_method_call_respond(method_call, response, nullptr);
    return;
  }

  g_autoptr(FlMethodResponse) response = MakeShareResultResponse(
      "unavailable", nullptr,
      "No suitable Linux share handler was available.");
  fl_method_call_respond(method_call, response, nullptr);
}

static void xue_hua_navite_share_plugin_handle_method_call(
    XueHuaNaviteSharePlugin* self, FlMethodCall* method_call) {
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);

  if (std::strcmp(method, "share") == 0) {
    handle_share(self, method_call, args);
    return;
  }

  g_autoptr(FlMethodResponse) response = nullptr;
  if (std::strcmp(method, "canShare") == 0) {
    response = xue_hua_share_can_share(args);
  } else if (std::strcmp(method, "getCapabilities") == 0) {
    response = xue_hua_share_get_capabilities();
  } else if (std::strcmp(method, "cleanupTempFiles") == 0) {
    response = xue_hua_share_cleanup_temp_files();
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

static void xue_hua_navite_share_plugin_dispose(GObject* object) {
  XueHuaNaviteSharePlugin* self = XUE_HUA_NAVITE_SHARE_PLUGIN(object);
  if (self->channel != nullptr) {
    FlMethodChannel* channel = self->channel;
    self->channel = nullptr;
    g_object_remove_weak_pointer(G_OBJECT(channel),
                                 reinterpret_cast<gpointer*>(&self->channel));
    fl_method_channel_set_method_call_handler(channel, nullptr, nullptr,
                                              nullptr);
  }
  g_clear_object(&self->registrar);
  G_OBJECT_CLASS(xue_hua_navite_share_plugin_parent_class)->dispose(object);
}

static void xue_hua_navite_share_plugin_class_init(
    XueHuaNaviteSharePluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = xue_hua_navite_share_plugin_dispose;
}

static void xue_hua_navite_share_plugin_init(XueHuaNaviteSharePlugin* self) {
  self->registrar = nullptr;
  self->channel = nullptr;
}

static void method_call_cb(FlMethodChannel* /*channel*/,
                           FlMethodCall* method_call,
                           gpointer user_data) {
  XueHuaNaviteSharePlugin* plugin = XUE_HUA_NAVITE_SHARE_PLUGIN(user_data);
  xue_hua_navite_share_plugin_handle_method_call(plugin, method_call);
}

void xue_hua_navite_share_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  XueHuaNaviteSharePlugin* plugin = XUE_HUA_NAVITE_SHARE_PLUGIN(
      g_object_new(xue_hua_navite_share_plugin_get_type(), nullptr));
  plugin->registrar = FL_PLUGIN_REGISTRAR(g_object_ref(registrar));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel =
      fl_method_channel_new(fl_plugin_registrar_get_messenger(registrar),
                            kChannelName, FL_METHOD_CODEC(codec));
  plugin->channel = channel;
  g_object_add_weak_pointer(G_OBJECT(channel),
                            reinterpret_cast<gpointer*>(&plugin->channel));
  fl_method_channel_set_method_call_handler(
      channel, method_call_cb, g_object_ref(plugin), g_object_unref);

  g_object_unref(plugin);
}
