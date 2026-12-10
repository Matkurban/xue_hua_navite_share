#include "handlers/file_manager_handler.h"

#include <gio/gio.h>
#include <glib.h>

namespace xue_hua_navite_share {

bool FileManagerHandler::RevealFiles(
    const std::vector<std::string>& file_paths) {
  if (file_paths.empty()) {
    return false;
  }

  g_autoptr(GError) error = nullptr;
  g_autoptr(GDBusConnection) bus =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, &error);
  if (bus != nullptr) {
    GVariantBuilder uri_builder;
    g_variant_builder_init(&uri_builder, G_VARIANT_TYPE("as"));
    bool has_uri = false;
    for (const auto& path : file_paths) {
      g_autofree gchar* canonical =
          g_canonicalize_filename(path.c_str(), nullptr);
      if (canonical == nullptr) {
        continue;
      }
      g_autofree gchar* uri = g_filename_to_uri(canonical, nullptr, nullptr);
      if (uri != nullptr) {
        g_variant_builder_add(&uri_builder, "s", uri);
        has_uri = true;
      }
    }
    if (has_uri) {
      g_autoptr(GVariant) reply = g_dbus_connection_call_sync(
          bus, "org.freedesktop.FileManager1", "/org/freedesktop/FileManager1",
          "org.freedesktop.FileManager1", "ShowItems",
          g_variant_new("(ass)", &uri_builder, ""), nullptr,
          G_DBUS_CALL_FLAGS_NONE, 3000, nullptr, &error);
      if (reply != nullptr) {
        return true;
      }
    } else {
      g_variant_builder_clear(&uri_builder);
    }
  }

  g_autofree gchar* canonical_first =
      g_canonicalize_filename(file_paths.front().c_str(), nullptr);
  if (canonical_first == nullptr) {
    return false;
  }
  g_autofree gchar* dir_name = g_path_get_dirname(canonical_first);
  g_autofree gchar* dir_uri = g_filename_to_uri(dir_name, nullptr, nullptr);
  if (dir_uri != nullptr) {
    return g_app_info_launch_default_for_uri(dir_uri, nullptr, nullptr);
  }
  return false;
}

}  // namespace xue_hua_navite_share
