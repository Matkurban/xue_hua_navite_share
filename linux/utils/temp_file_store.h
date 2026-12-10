#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_TEMP_FILE_STORE_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_TEMP_FILE_STORE_H_

#include <cstddef>
#include <cstdint>
#include <string>

namespace xue_hua_navite_share {

/// Manages isolated temporary files in `/tmp/xue_hua_share_temp/` on Linux.
class TempFileStore {
 public:
  static std::string WriteMemoryTempFile(const uint8_t* bytes,
                                         size_t length,
                                         const char* file_name);
  static int Cleanup();
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_TEMP_FILE_STORE_H_
