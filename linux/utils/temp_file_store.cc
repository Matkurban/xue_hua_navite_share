#include "utils/temp_file_store.h"

#include <glib.h>
#include <glib/gstdio.h>

#include <atomic>
#include <cstring>

namespace xue_hua_navite_share {

namespace {
constexpr char kTempDirName[] = "xue_hua_share_temp";
std::atomic<uint64_t> g_temp_file_counter{0};
}  // namespace

std::string TempFileStore::WriteMemoryTempFile(const uint8_t* bytes,
                                               size_t length,
                                               const char* file_name) {
  g_autofree gchar* temp_dir =
      g_build_filename(g_get_tmp_dir(), kTempDirName, nullptr);
  g_mkdir_with_parents(temp_dir, 0700);

  std::string safe_name =
      (file_name && std::strlen(file_name) > 0) ? file_name : "shared_file.bin";
  for (char& c : safe_name) {
    if (!g_ascii_isalnum(c) && c != '.' && c != '_' && c != '-') {
      c = '_';
    }
  }

  gint64 now_us = g_get_real_time();
  uint64_t seq = g_temp_file_counter.fetch_add(1, std::memory_order_relaxed);
  g_autofree gchar* numbered_name = g_strdup_printf(
      "%" G_GINT64_FORMAT "_%" G_GUINT64_FORMAT "_%s", now_us, seq,
      safe_name.c_str());
  g_autofree gchar* full_path =
      g_build_filename(temp_dir, numbered_name, nullptr);

  g_autoptr(GError) error = nullptr;
  if (!g_file_set_contents(full_path, reinterpret_cast<const gchar*>(bytes),
                           static_cast<gssize>(length), &error)) {
    return "";
  }
  return std::string(full_path);
}

int TempFileStore::Cleanup() {
  g_autofree gchar* temp_dir =
      g_build_filename(g_get_tmp_dir(), kTempDirName, nullptr);
  int deleted_count = 0;
  GDir* dir = g_dir_open(temp_dir, 0, nullptr);
  if (dir != nullptr) {
    const gchar* name = nullptr;
    while ((name = g_dir_read_name(dir)) != nullptr) {
      g_autofree gchar* file_path = g_build_filename(temp_dir, name, nullptr);
      if (g_remove(file_path) == 0) {
        deleted_count++;
      }
    }
    g_dir_close(dir);
  }
  return deleted_count;
}

}  // namespace xue_hua_navite_share
