#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_TEMP_FILE_STORE_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_TEMP_FILE_STORE_H_

#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

namespace xue_hua_navite_share {

/// Manages isolated temporary files materialized from in-memory share items on Windows.
class TempFileStore {
 public:
  static std::filesystem::path GetTempDir();
  static std::wstring WriteMemoryTempFile(const std::vector<uint8_t>& bytes,
                                          const std::string& file_name);
  static int Cleanup();
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_TEMP_FILE_STORE_H_
